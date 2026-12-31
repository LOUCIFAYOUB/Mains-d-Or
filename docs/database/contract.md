# MAIN D’OR · Live database reference

Snapshot for `cizvigmaxcycxqfdrcoi`. This is the pre-migration state. All 11 tables use RLS. See [review and release conditions](README.md).

## adresse

| Column | Type | Nullable | Default or identity |
|---|---|---|---|
| id | bigint | no | identity always |
| client_id | uuid | no | — |
| libelle | text | no | — |
| nom_destinataire | text | no | — |
| rue | text | no | — |
| ville | text | no | — |
| code_postal | text | yes | — |
| pays | text | no | 'Maroc'::text |
| telephone | text | no | — |
| created_at | timestamp with time zone | no | now() |
| updated_at | timestamp with time zone | no | now() |

```sql
FOREIGN KEY (client_id) REFERENCES profile(id)
PRIMARY KEY (id)
```

Application grants before RLS

- authenticated · * · DELETE,SELECT
- authenticated · client_id · INSERT
- authenticated · code_postal · INSERT,UPDATE
- authenticated · libelle · INSERT,UPDATE
- authenticated · nom_destinataire · INSERT,UPDATE
- authenticated · pays · INSERT,UPDATE
- authenticated · rue · INSERT,UPDATE
- authenticated · telephone · INSERT,UPDATE
- authenticated · ville · INSERT,UPDATE

Policies

- INSERT · {authenticated} · Clients can create their own addresses
- DELETE · {authenticated} · Clients can delete their own addresses
- UPDATE · {authenticated} · Clients can update their own addresses
- SELECT · {authenticated} · Clients can view their own addresses

## avis

| Column | Type | Nullable | Default or identity |
|---|---|---|---|
| id | bigint | no | identity always |
| client_id | uuid | no | — |
| produit_id | bigint | no | — |
| note | integer | no | — |
| commentaire | text | yes | — |
| created_at | timestamp with time zone | no | now() |
| updated_at | timestamp with time zone | no | now() |

```sql
FOREIGN KEY (client_id) REFERENCES profile(id)
UNIQUE (client_id, produit_id)
CHECK (((note >= 1) AND (note <= 5)))
PRIMARY KEY (id)
FOREIGN KEY (produit_id) REFERENCES produit(id)
```

Application grants before RLS

- anon · * · SELECT
- authenticated · * · SELECT
- authenticated · client_id · INSERT
- authenticated · commentaire · INSERT
- authenticated · note · INSERT
- authenticated · produit_id · INSERT

Policies

- INSERT · {authenticated} · Clients can create reviews for purchased products
- SELECT · {anon,authenticated} · Everyone can view reviews

## boutique

| Column | Type | Nullable | Default or identity |
|---|---|---|---|
| id | bigint | no | identity always |
| artisan_id | uuid | no | — |
| nom | text | no | — |
| description | text | yes | — |
| ville | text | no | — |
| logo_url | text | yes | — |
| image_url | text | yes | — |
| statut | text | no | 'en_attente'::text |
| created_at | timestamp with time zone | no | now() |
| updated_at | timestamp with time zone | no | now() |

```sql
FOREIGN KEY (artisan_id) REFERENCES profile(id)
PRIMARY KEY (id)
CHECK ((statut = ANY (ARRAY['en_attente'::text, 'approuvee'::text, 'refusee'::text])))
```

Application grants before RLS

- anon · * · SELECT
- authenticated · * · SELECT
- authenticated · artisan_id · INSERT
- authenticated · description · INSERT,UPDATE
- authenticated · image_url · INSERT,UPDATE
- authenticated · logo_url · INSERT,UPDATE
- authenticated · nom · INSERT,UPDATE
- authenticated · ville · INSERT,UPDATE

Policies

- SELECT · {authenticated} · Admins can view all shops
- INSERT · {authenticated} · Artisans can create their own shop
- UPDATE · {authenticated} · Artisans can update their own shop
- SELECT · {authenticated} · Artisans can view their own shop
- SELECT · {anon,authenticated} · Everyone can view approved shops

## categorie

| Column | Type | Nullable | Default or identity |
|---|---|---|---|
| id | bigint | no | identity always |
| nom | text | no | — |
| description | text | yes | — |
| image_url | text | yes | — |
| created_at | timestamp with time zone | no | now() |

```sql
UNIQUE (nom)
PRIMARY KEY (id)
```

Application grants before RLS

- anon · * · SELECT
- authenticated · * · SELECT

Policies

- SELECT · {anon,authenticated} · Everyone can view categories

## commande

| Column | Type | Nullable | Default or identity |
|---|---|---|---|
| id | bigint | no | identity always |
| client_id | uuid | no | — |
| boutique_id | bigint | no | — |
| montant_total | numeric(12,2) | no | — |
| statut | text | no | 'en_attente'::text |
| adresse_livraison | jsonb | no | — |
| created_at | timestamp with time zone | no | now() |
| updated_at | timestamp with time zone | no | now() |

```sql
FOREIGN KEY (boutique_id) REFERENCES boutique(id)
FOREIGN KEY (client_id) REFERENCES profile(id)
CHECK ((montant_total >= (0)::numeric))
PRIMARY KEY (id)
CHECK ((statut = ANY (ARRAY['en_attente'::text, 'confirmee'::text, 'en_preparation'::text, 'expediee'::text, 'livree'::text, 'annulee'::text])))
```

Application grants before RLS

- authenticated · * · SELECT

Policies

- SELECT · {authenticated} · Admins can view all orders
- SELECT · {authenticated} · Artisans can view their shop orders
- SELECT · {authenticated} · Clients can view their own orders

## ligne_commande

| Column | Type | Nullable | Default or identity |
|---|---|---|---|
| id | bigint | no | identity always |
| commande_id | bigint | no | — |
| produit_id | bigint | no | — |
| nom_produit | text | no | — |
| quantite | integer | no | — |
| prix_unitaire | numeric(10,2) | no | — |
| created_at | timestamp with time zone | no | now() |

```sql
FOREIGN KEY (commande_id) REFERENCES commande(id)
PRIMARY KEY (id)
CHECK ((prix_unitaire > (0)::numeric))
FOREIGN KEY (produit_id) REFERENCES produit(id)
CHECK ((quantite > 0))
```

Application grants before RLS

- authenticated · * · SELECT

Policies

- SELECT · {authenticated} · Admins can view all order items
- SELECT · {authenticated} · Artisans can view their shop order items
- SELECT · {authenticated} · Clients can view their order items

## ligne_panier

| Column | Type | Nullable | Default or identity |
|---|---|---|---|
| id | bigint | no | identity always |
| panier_id | bigint | no | — |
| produit_id | bigint | no | — |
| quantite | integer | no | 1 |
| created_at | timestamp with time zone | no | now() |
| updated_at | timestamp with time zone | no | now() |

```sql
FOREIGN KEY (panier_id) REFERENCES panier(id) ON DELETE CASCADE
UNIQUE (panier_id, produit_id)
PRIMARY KEY (id)
FOREIGN KEY (produit_id) REFERENCES produit(id)
CHECK ((quantite > 0))
```

Application grants before RLS

- authenticated · * · SELECT

Policies

- INSERT · {authenticated} · Clients can add cart items
- DELETE · {authenticated} · Clients can delete cart items
- UPDATE · {authenticated} · Clients can update cart items
- SELECT · {authenticated} · Clients can view their cart items

## notification

| Column | Type | Nullable | Default or identity |
|---|---|---|---|
| id | bigint | no | identity always |
| utilisateur_id | uuid | no | — |
| titre | text | no | — |
| message | text | no | — |
| type | text | no | — |
| reference_id | bigint | yes | — |
| est_lue | boolean | no | false |
| created_at | timestamp with time zone | no | now() |

```sql
PRIMARY KEY (id)
CHECK ((type = ANY (ARRAY['nouvelle_commande'::text, 'statut_commande'::text, 'boutique_approuvee'::text, 'boutique_refusee'::text, 'demande_boutique'::text])))
FOREIGN KEY (utilisateur_id) REFERENCES profile(id)
```

Application grants before RLS

- authenticated · * · SELECT
- authenticated · est_lue · UPDATE

Policies

- UPDATE · {authenticated} · Users can mark notifications as read
- SELECT · {authenticated} · Users can view their notifications

## panier

| Column | Type | Nullable | Default or identity |
|---|---|---|---|
| id | bigint | no | identity always |
| client_id | uuid | no | — |
| created_at | timestamp with time zone | no | now() |
| updated_at | timestamp with time zone | no | now() |

```sql
FOREIGN KEY (client_id) REFERENCES profile(id)
UNIQUE (client_id)
PRIMARY KEY (id)
```

Application grants before RLS

- authenticated · * · SELECT

Policies

- INSERT · {authenticated} · Clients can create their own cart
- SELECT · {authenticated} · Clients can view their own cart

## produit

| Column | Type | Nullable | Default or identity |
|---|---|---|---|
| id | bigint | no | identity by default |
| boutique_id | bigint | no | — |
| categorie_id | bigint | no | — |
| nom | text | no | — |
| description | text | yes | — |
| prix | numeric(10,2) | no | — |
| stock | integer | no | 0 |
| image_url | text | yes | — |
| created_at | timestamp with time zone | yes | now() |
| actif | boolean | no | true |
| updated_at | timestamp with time zone | no | now() |

```sql
FOREIGN KEY (boutique_id) REFERENCES boutique(id)
FOREIGN KEY (categorie_id) REFERENCES categorie(id)
PRIMARY KEY (id)
CHECK ((prix > (0)::numeric))
CHECK ((stock >= 0))
```

Application grants before RLS

- anon · * · SELECT
- authenticated · * · SELECT
- authenticated · actif · INSERT,UPDATE
- authenticated · boutique_id · INSERT
- authenticated · categorie_id · INSERT,UPDATE
- authenticated · description · INSERT,UPDATE
- authenticated · image_url · INSERT,UPDATE
- authenticated · nom · INSERT,UPDATE
- authenticated · prix · INSERT,UPDATE
- authenticated · stock · INSERT,UPDATE

Policies

- SELECT · {authenticated} · Admins can view all products
- INSERT · {authenticated} · Artisans can create their own products
- UPDATE · {authenticated} · Artisans can update their own products
- SELECT · {authenticated} · Artisans can view their own products
- SELECT · {anon,authenticated} · Everyone can view approved shop products

## profile

| Column | Type | Nullable | Default or identity |
|---|---|---|---|
| id | uuid | no | — |
| created_at | timestamp with time zone | no | now() |
| nom | text | no | — |
| role | text | yes | 'client'::text |

```sql
CHECK ((role = ANY (ARRAY['client'::text, 'artisan'::text, 'admin'::text])))
FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE
PRIMARY KEY (id)
```

Application grants before RLS

- authenticated · * · SELECT

Policies

- SELECT · {authenticated} · Users can view their own profile

## Functions and execution ACLs

Full SQL and owners are in [functions.json](functions.json). PostgreSQL X means EXECUTE.

```
ajouter_au_panier(bigint,integer) {postgres=X/postgres,authenticated=X/postgres,service_role=X/postgres}
changer_statut_commande(bigint,text) {postgres=X/postgres,authenticated=X/postgres,service_role=X/postgres}
client_a_achete_produit(uuid,bigint) {postgres=X/postgres,service_role=X/postgres,authenticated=X/postgres}
devenir_artisan() {postgres=X/postgres,authenticated=X/postgres}
handle_new_user() {postgres=X/postgres,service_role=X/postgres}
modifier_quantite_panier(bigint,integer) {postgres=X/postgres,authenticated=X/postgres,service_role=X/postgres}
notifier_demande_boutique() {postgres=X/postgres,service_role=X/postgres}
notifier_nouvelle_commande() {postgres=X/postgres,service_role=X/postgres}
notifier_statut_boutique() {postgres=X/postgres,service_role=X/postgres}
notifier_statut_commande() {postgres=X/postgres,service_role=X/postgres}
restaurer_stock_commande_annulee() {postgres=X/postgres,service_role=X/postgres}
supprimer_du_panier(bigint) {postgres=X/postgres,authenticated=X/postgres,service_role=X/postgres}
traiter_boutique(bigint,text) {postgres=X/postgres,service_role=X/postgres,authenticated=X/postgres}
update_updated_at() {postgres=X/postgres,service_role=X/postgres}
valider_panier(bigint) {postgres=X/postgres,service_role=X/postgres,authenticated=X/postgres}
verrouiller_panier() {postgres=X/postgres,service_role=X/postgres}
```
