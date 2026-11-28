"""Compare two database metadata exports without connecting to Supabase."""
import argparse
import csv
import json
import re
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
EXPORTS = {
    "database_columns.csv": ("table_name", "column_name"),
    "database_constraints.csv": ("schema_name", "table_name", "constraint_name"),
    "database_functions.csv": ("schema_name", "function_name"),
    "database_function_permissions.csv": ("function_name",),
    "database_permissions.csv": ("table_schema", "table_name", "grantee", "privilege_type"),
    "database_policies.csv": ("schemaname", "tablename", "policyname"),
    "database_rls_status.csv": ("schema_name", "table_name"),
    "database_triggers.csv": ("schema_name", "table_name", "trigger_name"),
}
MODULES = {
    "adresse": "Addresses / Checkout",
    "avis": "Reviews",
    "boutique": "Catalogue / Artisan / Administration",
    "categorie": "Catalogue",
    "commande": "Checkout / Orders / Artisan / Administration",
    "ligne_commande": "Orders",
    "ligne_panier": "Cart / Checkout",
    "notification": "Notifications",
    "panier": "Cart / Checkout",
    "produit": "Catalogue / Cart / Artisan / Administration",
    "profile": "Auth / Profiles / Roles",
}
RPC_MODULES = {
    "ajouter_au_panier": "Cart", "modifier_quantite_panier": "Cart",
    "supprimer_du_panier": "Cart", "valider_panier": "Checkout",
    "changer_statut_commande": "Orders / Artisan / Administration",
    "traiter_boutique": "Administration",
    "client_a_achete_produit": "Reviews",
}


def read_groups(folder, name, identity):
    path = folder / name
    with path.open(encoding="utf-8-sig", newline="") as handle:
        reader = csv.DictReader(handle, strict=True)
        if not set(identity).issubset(reader.fieldnames or []):
            raise ValueError(f"{path} has unexpected CSV headers")
        groups = defaultdict(list)
        for row in reader:
            if None in row or any(value is None for value in row.values()):
                raise ValueError(f"{path} contains a malformed row")
            key = tuple(row[field] for field in identity)
            if not all(key):
                raise ValueError(f"{path} has an empty identity field")
            groups[key].append(row)
    return {key: sorted(entries, key=lambda row: json.dumps(row, sort_keys=True))
            for key, entries in groups.items()}


def resource_for(identity, key):
    return next((key[identity.index(field)] for field in
                 ("table_name", "tablename", "function_name") if field in identity), "")


def names_in(pattern, candidates):
    return sorted(name for name, text in candidates.items() if pattern.search(text))


def impact(resource, dart, requests):
    pattern = re.compile(rf"\b{re.escape(resource)}\b")
    services = names_in(pattern, dart)
    if resource == "profile":
        services = sorted(set(services + ["auth_service.dart", "profile_service.dart", "marketplace_access.dart"]))
    return services, names_in(pattern, requests)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("candidate", type=Path, help="Directory containing all eight candidate CSV exports")
    parser.add_argument("--baseline", type=Path, default=HERE)
    args = parser.parse_args()
    collection = json.loads((ROOT / "docs/api/main-dor-api.postman_collection.json").read_text(encoding="utf-8"))
    requests = {
        item["name"]: item["request"]["url"]["raw"]
        for folder in collection["item"] for group in folder["item"] for item in group["item"]
    }
    dart = {path.name: path.read_text(encoding="utf-8")
            for path in (ROOT / "app/lib/data/service").glob("*.dart")}
    resources = set()
    changes = 0
    for name, identity in EXPORTS.items():
        baseline = read_groups(args.baseline, name, identity)
        candidate = read_groups(args.candidate, name, identity)
        for key in sorted(baseline.keys() | candidate.keys()):
            old, new = baseline.get(key), candidate.get(key)
            if old == new:
                continue
            status = "added" if old is None else "removed" if new is None else "changed"
            fields = set()
            if old and new:
                if len(old) != len(new):
                    fields.add("overload/row count")
                for before, after in zip(old, new):
                    fields.update(k for k in before.keys() | after.keys()
                                  if before.get(k) != after.get(k))
            print(f"{name}: {status} {'.'.join(key)}"
                  + (f" [{', '.join(sorted(fields))}]" if fields else ""))
            resources.add(resource_for(identity, key))
            changes += 1
    print(f"Metadata identities changed: {changes}")
    for name in sorted(resources - {""}):
        services, tests = impact(name, dart, requests)
        print(f"Review {MODULES.get(name, RPC_MODULES.get(name, 'database owner review'))}: {name}")
        print(f"  Dart: {', '.join(services) or 'review manually'}")
        print(f"  Request variants: {', '.join(tests) or 'review manually'}")


if __name__ == "__main__":
    main()
