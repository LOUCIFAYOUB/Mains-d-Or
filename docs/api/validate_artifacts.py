"""Check generated API artifacts without network access or third-party packages."""
import csv
import json
import re
from pathlib import Path

HERE = Path(__file__).resolve().parent
BACKEND = HERE.parent / "backend"


def read_json(filename):
    return json.loads((HERE / filename).read_text(encoding="utf-8"))


def rows(filename):
    with (BACKEND / filename).open(encoding="utf-8-sig", newline="") as file:
        return list(csv.DictReader(file))


def check(condition, message):
    if not condition:
        raise ValueError(message)


def walk_json(value):
    yield value
    if isinstance(value, dict):
        for child in value.values():
            yield from walk_json(child)
    elif isinstance(value, list):
        for child in value:
            yield from walk_json(child)


collection = read_json("main-dor-api.postman_collection.json")
environment = read_json("main-dor-api.postman_environment.json")
openapi = read_json("openapi.json")

check(collection["info"]["schema"].endswith("/v2.1.0/collection.json"), "Collection is not v2.1")
check(openapi["openapi"] == "3.1.0", "OpenAPI must be 3.1.0")
folders = collection["item"]
check([f["name"][:2] for f in folders] == [f"{n:02d}" for n in range(1, 13)], "Missing API module")
requests = [request for f in folders for group in f["item"] for request in group["item"]]
names = {request["name"] for request in requests}
check(len(names) == len(requests), "Duplicate collection request ID")
check(folders[8]["item"][0]["item"] == [], "Storage must stay blocked")

scripts = {event["listen"]: event["script"]["exec"] for event in collection["event"]}
lines = scripts["prerequest"]
end = lines.index("};")
registry = json.loads("{" + "\n".join(lines[1:end]).rstrip(",") + "}")
check(set(registry) == names, "Incomplete request metadata")
for key, metadata in registry.items():
    check(metadata["id"] == key and metadata["status"], f"Missing metadata for {key}")

values = {entry["key"]: entry["value"] for entry in environment["values"]}
check(len(values) == len(environment["values"]), "Duplicate environment keys")
check(values["run_mode"] == "public", "Default must be public")
check(values["allow_isolated_operations"] == "NO", "Isolation must be opt-in")
for key, value in values.items():
    if re.search(r"password|token|key|_email$|_url$", key):
        check(value == "", f"Sensitive input has a default value: {key}")

column_rows = [{"table_name": r["tbl"], "column_name": r["col"]}
               for r in read_json("../database/deployed/columns.json")]
table_columns = {}
for row in column_rows:
    table_columns.setdefault(row["table_name"], set()).add(row["column_name"])
for table, columns in table_columns.items():
    schema = openapi["components"]["schemas"][table]
    check(set(schema["required"]) == columns, f"OpenAPI required columns differ for {table}")
    check(columns.issubset(schema["properties"]), f"Missing OpenAPI column for {table}")

function_rows = read_json("../database/deployed/functions.json")
functions = {r["proname"] for r in function_rows if "authenticated=X/" in (r["acl"] or "")
             and "anon=X/" not in r["acl"] and not re.search(r"[{,]=X/", r["acl"])}
hosted = read_json("hosted.postman_collection.json")["item"]
check({i["name"] for i in hosted} == {"modifier_mon_nom", "annuler_ma_commande", "devenir_artisan"}, "Missing hosted RPC")
for item in hosted:
    check(item["name"] in functions and "skipRequest" in str(item["event"]), "Unsafe hosted RPC")
spec_rpcs = {path.split("/")[-1] for path in openapi["paths"] if path.startswith("/rest/v1/rpc/")}
check(functions == spec_rpcs, "OpenAPI RPC set differs from exported application grants")
operation_ids = set()
operation_pairs = set()
for path, methods in openapi["paths"].items():
    for method, operation in methods.items():
        check(method in {"get", "post", "patch", "put", "delete"}, f"Invalid method: {method}")
        op_id = operation["operationId"]
        check(op_id not in operation_ids, f"Duplicate OpenAPI operationId: {op_id}")
        operation_ids.add(op_id)
        operation_pairs.add((method.upper(), path))
        check(any(status.startswith("2") for status in operation["responses"]), f"No success status for {op_id}")
        check(set(operation["x-request-variants"]).issubset(names), f"Unknown request variant for {op_id}")
        parameters = [(p["in"], p["name"]) for p in operation.get("parameters", [])]
        check(len(parameters) == len(set(parameters)), f"Duplicate parameter for {op_id}")
        for security in operation["security"]:
            check(set(security).issubset(openapi["components"]["securitySchemes"]), f"Unknown scheme for {op_id}")
for node in walk_json(openapi):
    if isinstance(node, dict) and "$ref" in node:
        target = openapi
        for segment in node["$ref"].removeprefix("#/").split("/"):
            check(segment in target, f"Unresolved reference {node['$ref']}")
            target = target[segment]

permissions = {(r["tbl"], r["grantee"], privilege)
               for r in read_json("../database/deployed/grants.json")
               for privilege in r["priv"].split(",")}
db_methods = {"GET": "SELECT", "POST": "INSERT", "PATCH": "UPDATE", "DELETE": "DELETE"}
for group in folders:
    for subgroup in group["item"]:
        for item in subgroup["item"]:
            name, request = item["name"], item["request"]
            metadata = registry[name]
            path = "/" + "/".join(request["url"]["path"])
            method = request["method"]
            check(request["url"]["raw"].startswith("{{_base_url}}" + path), f"URL mismatch: {name}")
            check(set(metadata["variables"]).issubset(values), f"Missing environment input: {name}")
            check((request.get("body") is not None) == ("body" in metadata), f"Body mismatch: {name}")
            headers = {header["key"]: header["value"] for header in request["header"]}
            check(headers.get("apikey") == "{{_publishable_key}}", f"Incorrect API key header: {name}")
            check(("Authorization" in headers) == (metadata["r"] != "anon"), f"Bearer mismatch: {name}")
            if metadata["l"] == "public":
                check(method == "GET" and metadata["r"] == "anon", f"Unsafe default request: {name}")
                if path == "/rest/v1/produit":
                    query = {p["key"]: p["value"] for p in request["url"]["query"]}
                    check("boutique!inner" in query["select"] and query["actif"] == "eq.true"
                          and query["boutique.statut"] == "eq.approuvee", f"Missing visibility filter: {name}")
            if metadata.get("conditional") or group["name"].startswith("12"):
                continue
            check((method, path) in operation_pairs, f"Supported request missing in OpenAPI: {name}")
            if path.startswith("/rest/v1/") and not path.startswith("/rest/v1/rpc/"):
                table = path.split("/")[-1]
                role = "anon" if metadata["r"] == "anon" else "authenticated"
                check((table, role, db_methods[method]) in permissions, f"Missing exported table grant: {name}")

for method, path in operation_pairs:
    check(not path.startswith('/storage/'),
          f'Unverified operation in OpenAPI: {method} {path}')
for item in requests:
    raw = item['request']['url']['raw']
    check('devenir_artisan' not in raw and '/storage/' not in raw,
          'Unverified conversion or storage request')
    if item['name'] == 'cart-add':
        check('First-add cart creation is reported' in item['request']['description'],
              'Missing first-use contract caveat')

markdown = list(HERE.glob("*.md"))
for document in markdown:
    content = document.read_text(encoding="utf-8")
    for target in re.findall(r"\]\(([^)]+)\)", content):
        if target.startswith(("https://", "#")):
            continue
        relative_path = target.split("#", 1)[0]
        check((HERE / relative_path).exists(), f"Broken link in {document.name}: {target}")
reference = (HERE / "endpoints.md").read_text(encoding="utf-8")
check(all(f"### {name}\n" in reference for name in names), "Endpoint reference missing request")

for path in list(HERE.glob("*.json")) + markdown:
    content = path.read_text(encoding="utf-8")
    check(not re.search(r"sb_(?:secret|publishable)_[A-Za-z0-9_-]{16,}", content),
          f"Possible literal API key in {path.name}")
    check(not re.search(r"eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+", content),
          f"Possible literal JWT in {path.name}")

print(f"Validated {len(operation_pairs)} OpenAPI method/path pairs, {len(requests)} Postman requests,"
      f" {len(values)} environment variables, {len(markdown)} Markdown files and the metadata references.")
