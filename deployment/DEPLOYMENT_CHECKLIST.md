

# Dealer Store – Deployment Checklist

**Target org alias:** `b2bDeploymentOrg` (Developer Edition, NOT a sandbox -> Apex deploys run tests)
**Project:** DealerStore (API 66.0)
**Last updated:** 2026-10-05

How to read the status boxes for every step:

- `Dry run` = validated against the org, nothing changed
- `Deployed` = really pushed to the org
- `Verified (CLI)` = I confirmed from the command line that it is in the org
- `Tested (manual)` = YOU checked it in the org UI and it works

Only move to the next step after `Tested (manual)` is ticked.

---

## Safety rules (teammates also deploy to this org)

1. Always deploy with `-m` (specific components). NEVER `--source-dir force-app`, NEVER `manifest/package.xml`.
2. NEVER deploy the whole `Dealer_Store1` bundle, `NetworkBranding`, `mainAppPage`, theme layouts or styles. They are shared with the team.
3. Before every step: re-compare the shared items (only `detail_1Os`) with the org.
4. Every step: dry run first -> you approve -> real deploy -> verify -> you test.
5. No destructive changes (nothing is deleted from the org).

Teammates' work already in the org (do not touch): `Recurring_Order` page/route, `recurOrder` LWC, `productSpecifications` LWC, `DealerCreditController`, `RecurringOrderController`, `ContractStoreController`, B2B flows.

---

## HELD BACK (card design) – do NOT deploy yet

- [ ] LWC `dealerProductCard`
- [ ] LWC `dealerCardEnhancer`
- [ ] Static resource `DealerCardEnhance`
- [ ] Site view `detail_0ZG` (Category Detail, uses `c:dealerProductCard`) – deploy this LAST, after the LWC

---

## Step 0 – Safety backup (optional)

- [ ] Retrieve current `Dealer_Store1` site from org into a separate folder for rollback/compare

---

## Step 1 – Case fields

Components: `Case.Order_Summary__c`, `Case.Order_Number__c`, `Case.Cancellation_Reason__c`

- [x] Dry run (2026-10-05, Succeeded, 3/3 components "Created", Deploy ID 0Afg700000EK0VGCA1)
- [x] Deployed (2026-10-05, Succeeded, 3/3 Created, Deploy ID 0Afg700000EKFdxCAH)
- [x] Verified (CLI): all 3 found on Case via Tooling API; `Order_Summary__c` = Lookup to OrderSummary; picklist values: Wrong quantity, Duplicate order, Customer cancelled, Pricing issue, Other
- [x] Tested (manual, 2026-10-05): confirmed by Alen in the org. 3 fields visible on Case (Setup > Object Manager > Case > Fields); `Order_Summary__c` lookup points to Order Summary

### Commands used (Step 1)

**A. Dry run (validate only, nothing saved in the org):**

```
sf project deploy start -o b2bDeploymentOrg --test-level NoTestRun --dry-run ^
  -m "CustomField:Case.Order_Summary__c" -m "CustomField:Case.Order_Number__c" -m "CustomField:Case.Cancellation_Reason__c"
```

**B. Real deploy (the exact same command, only `--dry-run` removed):**

```
sf project deploy start -o b2bDeploymentOrg --test-level NoTestRun ^
  -m "CustomField:Case.Order_Summary__c" -m "CustomField:Case.Order_Number__c" -m "CustomField:Case.Cancellation_Reason__c"
```

**C. Verification (ask the org itself, not the deploy output):**

```
sf data query --use-tooling-api -o b2bDeploymentOrg ^
  -q "SELECT DeveloperName, TableEnumOrId, CreatedDate, CreatedBy.Name FROM CustomField WHERE DeveloperName IN ('Order_Summary','Order_Number','Cancellation_Reason') AND TableEnumOrId='Case'"
```

### Why each part


| Part                        | What it does                                                   | Why we use it                                                                                                                                                           |
| --------------------------- | -------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `sf project deploy start`   | Sends local source files to an org                             | The standard Salesforce CLI deploy command                                                                                                                              |
| `-o b2bDeploymentOrg`       | Chooses the target org by alias                                | Makes sure it cannot go to another org by accident (we have 4 orgs connected)                                                                                           |
| `-m "CustomField:Case.X"`   | `-m` = metadata. Format is `Type:Name`. One `-m` per component | Sends ONLY these 3 files. We avoid `--source-dir force-app` and `manifest/package.xml` because they would also push the whole shared site and overwrite teammates' work |
| `--test-level NoTestRun`    | Skips running Apex tests                                       | Fields contain no code, so there is nothing to test. (Step 2 uses a different test level.)                                                                              |
| `--dry-run`                 | Validate only                                                  | Shows what WOULD happen (`Created` vs `Changed`) before anything is saved                                                                                               |
| `--use-tooling-api` (query) | Queries metadata objects such as `CustomField`                 | Normal SOQL cannot read field definitions reliably; the Tooling API can                                                                                                 |
| `TableEnumOrId='Case'`      | Limits to fields on the Case object                            | `Order_Number` could exist on other objects too                                                                                                                         |


Why the dry run says `Created` and not `Changed`: `Created` = component did not exist in the org, so nobody else's work is overwritten. `Changed` would have meant it already existed and we would have stopped.

### Results (Step 1)


| Action           | Result                                                                                                                                                                                                    |
| ---------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Dry run (A)      | `Succeeded`. 3/3 components `Created`. Deploy ID `0Afg700000EK0VGCA1`. Nothing saved.                                                                                                                     |
| Real deploy (B)  | `Succeeded`. 3/3 components `Created`. Deploy ID `0Afg700000EKFdxCAH`. Took about 10 seconds.                                                                                                             |
| Verification (C) | 3 rows returned (`Cancellation_Reason`, `Order_Number`, `Order_Summary`), all on Case, all created 2026-10-05 05:24 UTC by user `B2B Commerce`.                                                           |
| Extra checks     | `Order_Summary__c` = Lookup to `OrderSummary` (relationship name `Cancellation_Requests`). `Cancellation_Reason__c` picklist = Wrong quantity, Duplicate order, Customer cancelled, Pricing issue, Other. |
| Manual test      | Passed. Alen found all 3 fields in Setup > Object Manager > Case.                                                                                                                                         |


Learning notes:

- "Succeeded" from the deploy only means Salesforce accepted the files. Step C is what proves they are really in the org.
- The deployed-by user shows as `B2B Commerce` because that is the user name on the `b2bDeploymentOrg` login, not a bug.
- If you ever see an empty result from a Tooling API query, check for a typo in a field name. The CLI can hide the error (an extra field such as `FullName` made one of my queries return nothing).
- Always check you are in the right org: host `orgfarm-6ce9a6eb7f-dev-ed.develop.my.salesforce.com`.

---

## Step 2 – Apex classes

Components (now 4 – a new test class was added): `OrderCancellationController`, `OrderCancellationControllerTest`, `ProcurementBenefitsController`, `ProcurementBenefitsControllerTest`
Depends on: Step 1 (controller reads/writes the Case fields)

- [x] Dry run #2 (2026-10-05, after adding tests): **Succeeded**, 4/4 components, 19/19 tests passed, coverage 89.2% / 100%, Deploy ID `0Afg700000EKG4fCAH`. Nothing saved.
- [x] Alen reviewed and approved the real deploy (2026-10-05)
- [x] Pre-deploy safety check: none of the 4 class names existed in the org (so nothing could be overwritten)
- [x] Deployed (2026-10-05, Succeeded, 4/4 `Created`, 19/19 tests, Deploy ID `0Afg700000EKMp7CAH`)
- [x] Verified (CLI): 4 classes exist and are `Active` (Tooling API query). Ran both test classes inside the org: 19/19 passed, `OrderCancellationController` 89%, `ProcurementBenefitsController` 100%
- [x] Tested (manual, 2026-10-05): confirmed by Alen, 4 classes found in Setup > Apex Classes. STEP 2 COMPLETE

Dry run #2 command (the one to repeat WITHOUT `--dry-run` for the real deploy):

```
sf project deploy start -o b2bDeploymentOrg --dry-run ^
  -m ApexClass:OrderCancellationController -m ApexClass:OrderCancellationControllerTest ^
  -m ApexClass:ProcurementBenefitsController -m ApexClass:ProcurementBenefitsControllerTest ^
  --test-level RunSpecifiedTests --tests OrderCancellationControllerTest --tests ProcurementBenefitsControllerTest
```


| Part                             | Why                                                                                   |
| -------------------------------- | ------------------------------------------------------------------------------------- |
| 4x `-m ApexClass:Name`           | Only our classes. Teammates' classes (`DealerCreditController`, etc.) are not touched |
| `--test-level RunSpecifiedTests` | Run only the tests we name, not the whole org (teammates' tests cannot block us)      |
| `--tests X --tests Y`            | The two test classes. Every class in the deploy needs >= 75% coverage from these      |
| `--dry-run`                      | Compile + run the tests in the org, then discard. Remove it for the real deploy       |


### Dry run #2 result – SUCCEEDED


| Check                                    | Result                                                                      |
| ---------------------------------------- | --------------------------------------------------------------------------- |
| Compile                                  | 4/4 components OK                                                           |
| Tests                                    | 19/19 passed (5 old + 7 new in OrderCancellation, 7 in ProcurementBenefits) |
| `OrderCancellationController` coverage   | 141/158 = **89.2%** (was 32%)                                               |
| `ProcurementBenefitsController` coverage | 35/35 = **100%** (was 0%)                                                   |


### What changed in the code (local files, 3 modified + 2 new)

Production code (small, called "test seams"). They are `@TestVisible private static` variables that are always empty/false in production, so behaviour for real users does not change. Tests set them to hand the code a pretend OrderSummary, because a real one cannot be created in tests (see findings below).

- `OrderCancellationController.cls`: +3 variables (`orderSummaryOverride`, `useOpenCaseOverride`, `openCaseOverride`) and 2 early `if (...) return` lines (in `loadAuthorizedOrderSummary` and `findOpenCancellationCase`).
- `ProcurementBenefitsController.cls`: +1 variable (`ordersOverride`); the order query is now wrapped in `if (orders == null) { ... }` so it still runs normally in production.

Test code:

- `OrderCancellationControllerTest.cls`: +7 tests (eligible / open request / wrong status, submit blocked cases, submit success creates a Case, insert failure returns a friendly message). Success tests run as a "Standard User" so they behave the same even after someone is granted the permission set later.
- `ProcurementBenefitsControllerTest.cls` (new) + `.cls-meta.xml`: 7 tests for each tier boundary (2500 / 5000 / 10000), no orders, missing amounts, and the real query path.

Risk note (resolved): this org is not a sandbox, so with `RunSpecifiedTests` EVERY class in the deploy needs >= 75% coverage on its own. First attempt (original code, no new tests) failed with 32% and 0%. Original analysis kept below for the record.

Risk (analysed 2026-10-05): this org is not a sandbox, so with `RunSpecifiedTests` EVERY class in the deploy needs >= 75% coverage on its own.

- `ProcurementBenefitsController`: no test class -> 0% coverage -> will fail.
- `OrderCancellationController`: existing tests only hit the early "validation" returns, not the success/Case-insert path -> probably below 75%.
- Decision needed before the real deploy: add/extend tests locally (recommended) vs. other options. The dry run shows the exact coverage numbers.

### Dry run #1 result (2026-10-05, as-is, no code changes) – FAILED on coverage only

Deploy ID `0Afg700000EKJo1CAH`. Nothing saved in the org.


| Check                                    | Result                                                                                      |
| ---------------------------------------- | ------------------------------------------------------------------------------------------- |
| Compile (3/3 components)                 | OK, 0 component errors (so the Step 1 fields are found and the OrderSummary fields resolve) |
| Tests run                                | 5/5 passed, 0 failures                                                                      |
| `OrderCancellationController` coverage   | 49/153 lines = **32.0%** (needs 75%)                                                        |
| `ProcurementBenefitsController` coverage | **0%** (needs 75%)                                                                          |


Meaning: the code is fine and the tests pass, we simply do not have enough tests. Fix = write tests, then re-run the dry run.

### Findings while preparing the tests (2026-10-05) – read-only probes, all rolled back, nothing left in the org

1. **Step 1 fields have NO field-level security (FLS) for anyone yet.** Deploying a custom field does not grant access to any profile (even Admin). Proof: SOQL as the deploy user says `No such column 'Order_Number__c' on entity 'Case'`, and Apex says `Field does not exist: Order_Summary__c on Case`, even though Setup shows the fields. The permission set `Dealer_Store_Order_Cancellation` (Step 3) is what grants access. Consequence: the controller's `WITH SECURITY_ENFORCED` query on `Order_Summary__c` would throw for a user without the permission set, in tests and in real life.
2. `**OrderSummary` cannot be inserted directly.** A plain `insert` gives `INSUFFICIENT_ACCESS_ON_CROSS_REFERENCE_ENTITY`. It must be created from an activated Order via `ConnectApi.OrderSummaryCreation.createOrderSummary`.
3. **That creation needs an order delivery group on each order item**, and the `OrderItem` delivery-group field is not visible to the deploy user in this org (describe does not list it), so building real Order Summary test data is blocked or very brittle right now.
4. `AccountId`, `GrandTotalAmount`, `TotalAdjDistAmount` on `OrderSummary` are not writable (calculated), so tests cannot simply set them.

What this means: the 75% coverage fix is harder than "just add tests". Alen chose option B (small `@TestVisible` test seams in the production classes) -> see Dry run #2 above.

Also learned while writing the tests: a Standard User cannot set Case `SuppliedEmail` (no field permission), Salesforce silently drops it. That is why the permission set in Step 3 lists that field.

Why the numbers are low: the 5 existing tests only hit the early "validation failed" returns. Lines after that (finding the order, open-case check, building and inserting the Case) never run in a test.

Notes:

- The deployed-by user shows as `B2B Commerce` (that is the name on the `b2bDeploymentOrg` login).
- `ProcurementBenefitsController` shows API v67 in the org, the others v66. That is just what each local `.cls-meta.xml` says; harmless.
- The org's stored coverage stayed at 0 right after the deploy: a deploy checks coverage at deploy time but does not save it. Running the tests in the org (`sf apex run test -o b2bDeploymentOrg --class-names OrderCancellationControllerTest --class-names ProcurementBenefitsControllerTest --code-coverage --wait 10`) stores it. This matters if a teammate later deploys with `RunLocalTests`: our tests will run too and they pass.

---

## Step 3 – Permission set

Component: `Dealer_Store_Order_Cancellation`
Depends on: Steps 1 and 2 (it grants the Apex class and the Case fields)

- [x] Pre-check: no permission set with this name (or similar) exists in the org
- [x] Dry run (2026-10-05): **Succeeded**, 1/1 `Created`, Deploy ID `0Afg700000EK3gECAT`. Nothing saved.
- [x] Alen chose to ADD `ProcurementBenefitsController` class access to this permission set (local file edited: +1 `classAccesses` block, 4 lines)
- [x] Dry run #2 (2026-10-05, with the added class access): **Succeeded**, 1/1 `Created`, Deploy ID `0Afg700000EKQntCAH`. Nothing saved.
- [x] Alen approved the real deploy of the updated permission set (2026-10-05)
- [x] Pre-check right before deploy: permission set not in org (0 rows)
- [x] Deployed (2026-10-05, Succeeded, 1/1 `Created`, Deploy ID `0Afg700000EKR0nCAH`)
- [x] Verified (CLI): queried the org's permission-set tables. Both Apex classes granted; Case object create+read (no edit/delete); 9 Case fields read+edit (see note on `Case.Status` below)
- [x] Tested (manual, 2026-10-05): Alen confirmed the Apex classes and objects are in the permission set. STEP 3 COMPLETE. (Not assigned to anyone yet.)

Verification result (what the org holds):


| Item                        | In org                                                                                                                                         |
| --------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------- |
| Apex classes                | `OrderCancellationController`, `ProcurementBenefitsController`                                                                                 |
| Case object                 | create=true, read=true, edit=false, delete=false                                                                                               |
| Case fields (all read+edit) | `Cancellation_Reason__c`, `Order_Number__c`, `Order_Summary__c`, `AccountId`, `ContactId`, `Description`, `Origin`, `Subject`, `SuppliedEmail` |


Note on `Case.Status`: the file lists it, but the org shows 9 fields, not 10. Not a problem: Salesforce does not store field-level permissions for `Case.Status` at all (0 rows anywhere in this org, versus 119 for `Subject`), because it is a system field that is always accessible. So the deploy silently skips it. Good to know: when a deployed file and an org query differ, check whether Salesforce simply never tracks that item.

Learning: Apex class access is stored by the class ID (`SetupEntityAccess.SetupEntityId`), not by name, so to verify it you query the IDs and then look up the class names.

```
sf project deploy start -o b2bDeploymentOrg --test-level NoTestRun --dry-run ^
  -m PermissionSet:Dealer_Store_Order_Cancellation
```


| Part                                               | Why                                                                                           |
| -------------------------------------------------- | --------------------------------------------------------------------------------------------- |
| `-m PermissionSet:Dealer_Store_Order_Cancellation` | Only this one permission set; no profiles are touched (profiles are shared by the whole team) |
| `--test-level NoTestRun`                           | A permission set has no code to test                                                          |
| `--dry-run`                                        | Validate first. Remove for the real deploy                                                    |


What this permission set grants (read from the local file):

- Apex class access: `OrderCancellationController` and `ProcurementBenefitsController` (the second was added on 2026-10-05 so buyers can open the Procurement Benefits page in Step 5)
- Case object: Read + Create (no Edit, no Delete, no View All)
- Case fields (read + edit): Subject, Description, Status, Origin, AccountId, ContactId, SuppliedEmail, and our 3 new fields (`Cancellation_Reason__c`, `Order_Number__c`, `Order_Summary__c`)

Things to know / open questions:

1. (RESOLVED) The original file did not grant access to `ProcurementBenefitsController`, so the Procurement Benefits page (Step 5) would have failed with an Apex-access error for buyers. Added to this permission set on 2026-10-05.
2. It does NOT grant read on `OrderSummary`. The cancellation class reads Order Summary, so buyers need that from their buyer profile / Commerce permission sets (they normally have it).
3. Deploying it does not give anyone access yet; someone has to ASSIGN it (Step 7). Until then even the admin user cannot read the 3 new Case fields from code.

Notes:

---

## Step 4 – Order Cancellation feature

Components: LWC `orderCancellationRequest` + site view `detail_1Os` (Order Summary page; SHARED – re-compare first)
Depends on: Steps 1-3

- [x] Re-compared `detail_1Os` with org (2026-10-05, retrieved a fresh copy): org copy last modified 2026-09-17 (untouched by teammates). Ignoring auto-generated IDs, the ONLY difference to our local file is the added `c:orderCancellationRequest` component (with `orderSummaryId = {!Route.recordId}`). `mobile.json`, `tablet.json`, `_meta.json` and the `Order_Summary` route are identical. Temporary snapshot folder deleted.
- [x] Dry run (2026-10-05): **Succeeded**, 2/2, Deploy ID `0Afg700000EKUEnCAP`. `orderCancellationRequest` = `Created`, `detail_1Os` = `Changed` (expected: it already exists, we only add our component). Nothing saved.
- [x] Alen approved the real deploy (2026-10-05)
- [x] Last-minute check before deploying: LWC not in org (0 rows); page content unchanged
- [x] Deployed (2026-10-05, Succeeded, 2/2, Deploy ID `0Afg700000EKZrBCAX`): `orderCancellationRequest` = `Created`, `detail_1Os` = `Changed`
- [x] Verified (CLI): LWC exists in org (v66). Re-retrieved the page from the org: it contains `c:orderCancellationRequest` with `orderSummaryId = {!Route.recordId}`. Only other difference to our local file: Salesforce added empty `"dxpStyle" : { }` blocks when saving (normal normalisation, harmless).
- [x] Site published (Alen, 2026-10-05 ~12:20 IST)
- [x] Permission set `Dealer_Store_Order_Cancellation` assigned (Alen, 2026-10-05): both `m@gmail.com` and `testb2b@g10.com` (verified by query)
- [x] Tested (manual) 2026-10-15: Order Summary page shows the cancel component; submitting showed "Cancellation request submitted - reference #00001026"; CLI confirms Case 00001026 exists (Status New, Origin Web, Subject "Cancellation request - BR24V-EO6YG-I2FSA-DTBSU")

**BLOCKER found 2026-10-05 (not caused by our deploy, as far as we can tell):** testing needs an Order Summary in status `Created`, and the org has 0 orders and 0 order summaries. Placing one needs Add to Cart -> Checkout, and Alen gets "unexpected error" on Add to Cart.

What I found (read-only checks):

- Buyer users in the org: `testb2b@g10.com` (account ElectronicsTestAccount) and `m@gmail.com` (account SportsTestAccount). Both active, profile `Custom Buyers Login`, both 
- have the `B2BBuyer` permission set, both accounts are in buyer groups linked to the Dealer Store.
- Store setup looks complete: catalog (51 category-product links), entitlement policy "All Access for Dealer Store" (64 entitled products), price book "Dealer Store Price Book" (135 active entries) linked to the store and buyer groups.
- Carts: `m@gmail.com` has an `Active` cart (Samsung microwave x50, created 2026-10-01). `testb2b@g10.com` has a cart stuck in status `**Checkout**` (last modified 2026-10-05 11:52 IST) that holds only a "FREE Shipping" charge and no real product. A cart stuck in Checkout is a prime suspect for Add to Cart errors for that user. NOT proven.
- No `CartValidationOutput` error rows exist, so Commerce did not log a cart validation error.
- Our deploy touched no cart, checkout, product or pricing items (only Case fields, 4 Apex classes, 1 permission set, 1 LWC, and the Order Summary page). One thing we cannot rule out: publishing the site publishes ALL pending site draft changes, including teammates' unpublished drafts.
- The buyer profile already has Case create/edit and OrderSummary read, so the Step 3 permission set mostly adds the Apex classes and the 3 new field permissions.

**Update 2026-10-05 ~12:47 IST:** Alen assigned the permission set to the buyer users (verified: both `m@gmail.com` and `testb2b@g10.com` now hold `Dealer_Store_Order_Cancellation`). Alen deleted the stuck cart; Add to Cart / checkout then got further: the checkout page shows contact, shipping address, shipping method and payment (Credit Card / Purchase Order), but with a banner "Something went wrong, please contact your admin for help." Browser console: two `422` errors on `/webruntime/...&htmlEncode=false` requests (that is the pattern LWR sites use for Apex calls). The `unload is not allowed` violation and the `404` for `...ardIcons.blank` are harmless noise.

**DISPROVED at 13:06 IST (kept for the record; the real cause is in the "Update 13:06" block right below this paragraph).** Earlier lead: the buyer users have NO access to these teammate Apex classes, all `@AuraEnabled` and related to the Purchase Order credit check on the checkout page: `SimplePOCreditValidatorController`, `DealerCreditController`. Also no access to `ContractStoreController`, `RecurringOrderController`, `ProductLaunchStatusController`. They DO have access to `CheckoutValidationController`, `InventoryService`, `EinsteinService`, `BusinessContextBuilder`, `ProductSpecificationController`, `AlternativeProductController`. The Purchase Order credit classes read Account fields `Purchase_Order_Credit_Limit__c`, `Purchase_Order_Used_Credit__c`, `Purchase_Order_Available_Credit__c` (these exist in the org, created 2026-09-21). No LWC in the org calls those two classes, so which page component or flow calls them is still unknown. To confirm: read the failing request's payload in the browser (Network tab, click the red 422 request, Payload tab: it names the Apex class + method) or turn on a debug log for the buyer user.

**Update 13:06 IST – real failing call identified (from Alen's browser Network tab):**

- Failing request: `PUT /services/data/v67.0/commerce/webstores/0ZEg7000001AfKfGAK/checkouts` with payload `{cartId: "active", deliveryAddressInput: {shouldUseDefaultAddress: true}}` -> `422 Unprocessable Content`. This is the standard Commerce **Checkout API**, NOT an Apex call, so the PO credit classes are NOT the cause (the earlier lead was wrong).
- Response: `"title": "One or more checkout integrations didn't work as expected."`, `"type": "/commerce/integrations/tax"`, `"detail": "Something went wrong, please contact your admin for help."`, cart message type `Taxes`, severity Error. So **the tax step of checkout fails**. The cart itself is fine (status Checkout, total 11,913.00 USD, 57 units, shipping method FREE Shipping selected).
- Org facts (read-only queries): the Dealer Store's tax integration is `Tax__B2B_STOREFRONT__SfPaymentsTax` (StoreIntegratedService, type Tax). There are **0 Tax Engines**, 1 Tax Policy ("Default Tax Policy"), and **0 products have a Tax Policy assigned**. A `CartValidationOutput` row (type Taxes, level Error, 2026-10-05 07:34 UTC) confirms the failure was recorded.
- The earlier stuck `Checkout` cart (11:52 IST, holding only a FREE Shipping charge) is consistent with the same tax failure happening before today; so this predates our work.
- Most likely cause (NOT proven): the store's tax calculation is not fully configured in this org (no tax engine / products without a tax policy). This is store/commerce configuration, outside our Step 1-4 deployments. Nothing we deployed touches checkout, tax, products or carts.

**Further read-only investigation (13:30 IST):**

- The tax integration row (`StoreIntegratedService`, type Tax, `Tax__B2B_STOREFRONT__SfPaymentsTax`) was created 2026-09-24 and **last modified 2026-10-05 12:37 IST** by the shared login `B2B Commerce`. The Setup Audit Trail does NOT record this kind of change, so we cannot tell who changed it or what it was before. It is ~25 min before the failing checkout (13:03 IST). Not proof of anything.
- The org uses the standard checkout flow templates (`sfdc_checkout__*`, 15 subflows). No custom checkout flow, no payment gateways, no payment gateway providers, 0 tax engines. Salesforce Payments was switched on in the org on 2026-09-17.
- The Setup Audit Trail (last 30 days, 1071 rows) has NO entry about creating or changing a tax engine/policy/integration, so the tax setup was probably never done through Setup in this org, or was done in a way the trail does not log.
- **Everyone shares ONE login (`B2B Commerce`)**, so the audit trail cannot tell Alen's actions from teammates'. Changes seen today that are NOT ours (someone, possibly teammates, is working in the org right now): 11:12 `Waitlist` object permissions on profile Custom Buyers Login; 11:43 field permissions for `Product Specification` on that profile; 12:21 Account page layout `Commerce Account Layout`; 12:41 organization-wide default for Catalog (ProductCatalog) changed from Private to Public Read Only. Our changes today (10:54 fields, 11:24 Apex, 11:40 permission set, 12:11 LWC, 12:42 permission set assignments) are all in the trail as expected.
- Many "Login-As Test B2B Electronics Buyer" entries today (testing sessions).

**LIKELY ROOT CAUSE FOUND (13:20 IST) – store tax setup was started but never finished.**
Alen's screenshot of the store's Integrations > **Taxes** tab shows: provider = **Salesforce Tax Service** (native tax tables, gross taxation only), Tax Type = Gross, **Tax Policy ID = EMPTY**, no custom tax providers selected. Read-only org check:

- `TaxPolicy` "Default Tax Policy" exists (Id `1Tpg7000000DlsLCAS`, Active, selection = Manual) with a "Default Tax Treatment" (`1ttg7000000IpVVAA0`, tax code "Default Tax Code"). Both created 2026-09-24, the same day as the store's tax integration row (someone started the native tax setup then).
- `TaxRate` = 0 rows, `TaxGeoConfig` = 0 rows, `TaxTreatmentItem` = 0 rows, `TaxEngine` = 0 rows. So the treatment has no rate configured.
- 0 products have a tax policy assigned.
- So: the policy exists but the store does not point at it (blank Tax Policy ID), the treatment has no rate, and no product uses a policy. Matches the checkout error `Taxes` / `/commerce/integrations/tax`.
- Cart check: it holds Samsung 23L Grill Microwave (50 x 189 = 9,450) and IFB 24L Convection Microwave (57 x 209 = 11,913) + FREE Shipping.
Simplest thing to try first (store-wide setting, so agree with the team first): in the Taxes tab, click the pencil next to **Tax Policy ID**, enter `1Tpg7000000DlsLCAS`, save, then retry checkout. If it still fails, the next candidates are adding a tax rate (e.g. 0%) to the treatment and/or assigning the policy to products. NOT done by us. This is store configuration, outside Steps 1-4.

**RESOLVED (2026-10-15): a teammate had changed the store's Tax Type to Gross; Alen set it back to Net and checkout works again.** The org now has new OrderSummaries (latest 2026-10-13). No cancellation Cases yet. Step 4 manual test can now be done. Step 5 pre-check: no `procurement`* LWC or DigitalExperience items exist in the org, so Step 5 is all new (nothing to overwrite).

**UPDATE 13:23 IST – Tax Policy ID was set (Alen/team) to "Default Tax Policy". Result: the error CHANGED** from a generic tax failure to `No tax rates configured for this location.` (cart message type `Taxes`, 2 messages). So the policy link worked and checkout now reaches the rate lookup. Remaining gap (read-only checks): `TaxRate` = 0 rows, `TaxGeoConfig` = 0 rows, and `GeoCountry` / `GeoState` = 0 rows. The treatment's tax code is "Default Tax Code". Delivery address in the cart: Phoenix, AZ 85034, US. To fix, a tax rate must be created for country US (optionally state AZ) with tax code "Default Tax Code", e.g. 0%, plus a Tax Geo Config for US. NOT done yet; waiting for Alen's decision and team agreement.

Not fixed by us. Options are with Alen (see chat). Do not change store tax settings or product tax policies without agreeing with the teammate who owns the store setup.

How to assign the permission set (Alen does this):

1. Setup > Quick Find: "Permission Sets" > open **Dealer Store Order Cancellation**.
2. Click **Manage Assignments** > **Add Assignments**.
3. Tick the buyer test user (e.g. `m@gmail.com`) > **Next** > **Assign** > **Done**.
  (Alternative: Setup > Users > Users > click the user > "Permission Set Assignments" > Edit Assignments.)

Assign to ONE test user first, not everyone.

Lesson learned (important for the shared-item rule): `sf org list metadata` shows the SAME "last modified" date for `detail_1Os` even after our deploy (still 2026-09-17), so that date is NOT reliable for site pages. The real safety check is to RETRIEVE the page and compare its content (ignoring `id` and `sectionConfig` lines). Use that, not the date, before touching any shared page (also for Step 5 `detail_0ZG` in the final step).

```
sf project deploy start -o b2bDeploymentOrg --test-level NoTestRun --dry-run ^
  -m LightningComponentBundle:orderCancellationRequest ^
  -m "DigitalExperience:site/Dealer_Store1.sfdc_cms__view/detail_1Os"
```


| Part                                                                  | Why                                                                                                                                                                                                                                    |
| --------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `-m LightningComponentBundle:orderCancellationRequest`                | The cancel button/popup component (an LWC: HTML + JS + CSS in one bundle). Must exist in the org BEFORE the page that uses it, otherwise the page deploy fails                                                                         |
| `-m "DigitalExperience:site/Dealer_Store1.sfdc_cms__view/detail_1Os"` | Just ONE page of the Dealer Store site (the Order Summary detail page), not the whole site. `DigitalExperience` is the type for individual site pages/routes; `DigitalExperienceBundle` would be the whole site, which we never deploy |
| `--test-level NoTestRun`                                              | No Apex in this step                                                                                                                                                                                                                   |
| `--dry-run`                                                           | Validate first                                                                                                                                                                                                                         |


How the component works (read from `orderCancellationRequest.js`):

- On load it calls `OrderCancellationController.getEligibility(orderSummaryId)` (Step 2 Apex).
- Shows a **Request cancellation** button only if the order is `Created` (still being processed) and no open request exists; shows a "pending" banner if a request is already open; shows a message if the order is no longer eligible.
- Button opens a popup: reason picklist (the same 5 values as the Case field), optional comments, and a checkbox "I understand...". Submit is disabled until reason and checkbox are filled.
- Submit calls `OrderCancellationController.submitRequest(...)`, which creates the Case; on success it shows a banner with the Case reference number.
- The component is exposed for Experience Cloud pages only (`lightningCommunity__Page`) with one property, `orderSummaryId`, which the page fills with `{!Route.recordId}`.

What "Changed" means for the page: the dry run says `Changed` for `detail_1Os` because the page already exists. We checked the only change is our added component, so nothing of a teammate's is overwritten.

Needs (so the manual test works): a buyer user with the permission set from Step 3 assigned, an Order Summary for that buyer in status `Created`, and the site published after the deploy.

Notes:

---

## Step 5 – Procurement Benefits feature

Components: LWC `procurementBenefits`; views `My_Procurement_Benefits`, `Bulk_Procurement_Program`; routes `My_Procurement_Benefits__c`, `Bulk_Procurement_Program__c`
Depends on: Step 2 (`ProcurementBenefitsController`)

- [x] Dry run (2026-10-15): **Succeeded**, 5/5 components, all `Created` (nothing existed in the org before), Deploy ID `0Afg700000FR0OHCA1`. Nothing saved.
- [x] Deployed (2026-10-15, Succeeded, 5/5, 0 errors, all `Created`, Deploy ID `0Afg700000FR15pCAD`)
- [x] Verified (CLI): LWC `procurementBenefits` exists in org (exposed = true); all 4 DigitalExperience items (2 views, 2 routes) listed in org
- [x] Site published (Alen, 2026-10-15). My Procurement Benefits works. Bulk Procurement page loads but looks unstyled.

- **Styling fix (2026-10-15):** the Bulk page HTML used CSS classes (`bpp-`*) that only exist in the shared site `styles.css`. We do NOT deploy that file: the org copy is the empty default (3 lines) and our local copy (317 lines) also holds the held-back card-design styles. Fix: rewrote only the `richTextValue` of `Bulk_Procurement_Program` with inline styles (check marks / step numbers as real elements, auto-resizing grids). Only 1 line changed in the file. Dry run: Succeeded, 1/1 `Changed`, Deploy ID `0Afg700000FPuSJCA1`. Real deploy (2026-10-15): **Succeeded**, 1/1 `Changed`, Deploy ID `0Afg700000FRBBdCAP`. Verified by retrieving the page back: org content now has the inline styles and no `bpp-` classes. Card design / `styles.css` NOT deployed. Still to do: Alen publishes the site and checks the page.

- [x] Tested (manual): `/my-procurement-benefits` and `/bulk-procurement-program` load and show data

```
sf project deploy start -o b2bDeploymentOrg --test-level NoTestRun --dry-run ^
  -m LightningComponentBundle:procurementBenefits ^
  -m "DigitalExperience:site/Dealer_Store1.sfdc_cms__view/My_Procurement_Benefits" ^
  -m "DigitalExperience:site/Dealer_Store1.sfdc_cms__view/Bulk_Procurement_Program" ^
  -m "DigitalExperience:site/Dealer_Store1.sfdc_cms__route/My_Procurement_Benefits__c" ^
  -m "DigitalExperience:site/Dealer_Store1.sfdc_cms__route/Bulk_Procurement_Program__c"
```

Notes:

---

## Step 6 – Case routing flow

Component: `Case_Assignment_Router` (status is currently `Draft`)
Depends on: Omni-Channel service channel "Case Support Channel" + queues (Billing, General Cases, Premium Support, Technical Support). Check they exist first.

- [ ] Queues / service channel exist in org -> **NO (checked 2026-10-15)**: org has 0 queues (no Billing / General Cases / Premium Support / Technical Support) and only 2 service channels (Messaging, Phone); no `Case_Support_Channel`. No Case flows exist in the org yet.

- **Problems found in the flow file (it is a Draft, so it cannot run until activated):**
  1. Hard-coded queue IDs `00Gg5000004MkEn` (Billing) and `00Gg5000004Mdja` (Technical) belong to ANOTHER org (this org's IDs start `00Gg7`). They would not work here.
  2. Only Billing and Technical set the queue; General and Premium leave `QueueID` empty, so routing would have no queue.
  3. `SLA_Based_on_Priority` writes a number (4 / 24 / 48 hours) into `Case.Priority`, which is a picklist. That is almost certainly meant to go in a different field.
  4. It is a record-triggered AFTER-save flow (create AND update) that updates the same Case again, which can re-trigger itself.
  5. It needs the service channel `Case_Support_Channel`, which does not exist here.
  Safe to deploy only as Draft (inactive). Must NOT be activated until fixed.

- First dry run of the ORIGINAL flow (2026-10-15): Succeeded (`0Afg700000FS9EDCA1`) but Draft flows are only lightly validated, so that did not mean it worked. Also found: the org's Case object has NO `Required_Skills__c`, `Routing_Reason__c`, `SLA_Deadline__c` fields, and they were not in the repo either.

**FIX (2026-10-15), all additive (new items only), flow stays Draft:**
- NEW fields on Case: `Required_Skills__c` (Text 100), `Routing_Reason__c` (Text 255), `SLA_Deadline__c` (Date/Time).
- NEW queues: `Billing`, `General_Cases` (label "General Cases"), `Premium_Support`, `Technical_Support` (Case supported).
- NEW service channel: `Case_Support_Channel` (related entity Case).
- Flow changes: (1) queue found by developer name with a Get Records on Group, instead of hard-coded IDs from another org; (2) General and Premium now set a queue too; if the queue is not found the flow ends quietly; (3) removed the step that wrote 4/24/48 into the Priority picklist (the SLA deadline is still calculated); (4) trigger changed from Create+Update to **Create only**, so the flow cannot re-trigger itself and existing cases are not re-routed when edited; (5) status stays **Draft**.
- Note: Case `Type` picklist here is Mechanical/Electrical/Electronic/Structural/Other and Priority is High/Medium/Low, so the flow's `Type = Technical/Billing` and `Priority = Critical` checks never match (harmless); routing works from Subject/Description keywords and High priority.

- [x] Dry run #2 (2026-10-15, full bundle): **Succeeded**, 9/9 all `Created` (nothing existing is changed), 0 errors, Deploy ID `0Afg700000FSGpBCAX`. Nothing saved.
- **Added at Alen's request (2026-10-15), before deploying:** (a) routing configuration `Case_Support_Routing` (Least Active, priority 1, capacity weight 1; NEW) attached to all 4 queues; (b) queue members: the org has only 4 internal users (B2B Commerce = the team's shared admin login, Integration User, OrgFarm EPIC, Security User; no public groups, no agents), so **B2B Commerce** is added as member of all 4 queues. Gotcha found: in the metadata file the routing model must be written `LEAST_ACTIVE` (the API/SOQL name `LeastActive` is rejected).
- [x] Dry run #3 (2026-10-15, full bundle incl. routing config + members): **Succeeded**, 10/10 all `Created`, 0 errors, Deploy ID `0Afg700000FSJFCCA5`. Nothing saved.
- **RESEARCH 2026-10-15 – do we need this bundle? ON HOLD, NOT DEPLOYED.** Findings: (1) `DealerStore_Deployment_Manifest.csv` lists ONLY the flow `Case_Assignment_Router` (right next to the Web-to-Case settings: default response template "Support: Case Created (Web Inquiries)"). The 3 Case fields, 4 queues and service channel it depends on are NOT in the manifest and were never in the repo or the org, so the flow could never have worked as it was. (2) Nothing in the repo/docs explains why it exists; it belongs to the general support / Web-to-Case inquiry side, not to order cancellation. (3) Cancellation Case 00001026 is owned by the BUYER, not by admin, and there is no approve/reject mechanism today (Case.Status = New / Working / Escalated / Closed only). (4) If this flow were ever activated it would also grab cancellation Cases (they are created on create, Origin = Web) and move them to the General Cases queue, so it must be changed to skip cancellation Cases first. Decision: keep the files locally, do not deploy until the team confirms Web-to-Case routing is part of the use case.
- [ ] Deployed (ON HOLD, see research above)
- [ ] Verified (CLI)
- [ ] Tested (manual): queues + channel + routing config visible in Setup, flow visible in Setup > Flows as Draft

```
sf project deploy start -o b2bDeploymentOrg --test-level NoTestRun ^
  -m CustomField:Case.Required_Skills__c -m CustomField:Case.Routing_Reason__c -m CustomField:Case.SLA_Deadline__c ^
  -m QueueRoutingConfig:Case_Support_Routing ^
  -m Queue:Billing -m Queue:General_Cases -m Queue:Premium_Support -m Queue:Technical_Support ^
  -m ServiceChannel:Case_Support_Channel -m Flow:Case_Assignment_Router
```

Still NOT done (needs real people / decision): real support agents with Service Cloud / Omni-Channel access added to the queues, and Presence Configuration assigned to them. Until then, push routing has nobody to push to; members can still see and pick up cases from the queue list views. The flow stays Draft.

After deploy, before anyone activates the flow: add real agents to the queues, and decide on a routing configuration for the queues (push routing). Activation is a separate decision for Alen + team.

Notes:

---

## Finding 2026-10-16 – PO Credit Summary shows $0.00 (teammate's code, NOT ours, nothing changed by us)

Teammate items (live in the org only, not in this repo): Apex `DealerCreditController`, `SimplePOCreditValidatorController`, LWC `dealerCreditSummary` (+ `dealerCreditCheckoutValidator`).
- **NOT a permission problem.** The buyer profile (Custom Buyers Login) has access to both Apex classes and read access to all 3 Account credit fields (`Purchase_Order_Credit_Limit__c`, `_Used_Credit__c`, `_Available_Credit__c`).
- **Account data is fine:** ElectronicsTestAccount and SportsTestAccount have limit 5000 / available 5000; the two Silver accounts 2000.
- **Cause:** `DealerCreditController.getDealerCredit()` finds the Account by matching the logged-in user's EMAIL to a Contact email. The Electronics buyer's Contact (`003g700000eoiy5AAA`, linked to user `testb2b@g10.com`) has **no email (null)**, so no Contact is found, the method returns `null`, and the LWC turns "no data" into `$0.00` (its `formatCurrency` returns `$0.00` for empty values, and the page never shows errors). The Sports buyer's Contact has email `m@gmail.com`, which matches its user, so that buyer should show $5,000.
- **✅ DEPLOYED 2026-10-16, Deploy ID `0Afg700000FaKpCCAV`** (3/3 components, 5/5 tests). Baseline re-checked right before deploy (teammate had not changed anything). Org copy verified (new lookup present, classes Active). Waiting for Alen's manual test as `testb2b@g10.com` (expect $5,000.00) and `m@gmail.com`. Teammate must retrieve before editing these files.
- **FIX (details below)** Built on the CURRENT org versions (retrieved today; Apex last modified 2026-10-15 08:45 UTC, LWC 08:48 UTC, both by B2B Commerce).
  - `DealerCreditController`: same method name / return type / caching. New order: (1) Account of the Contact linked to the logged-in user (`User.Contact.AccountId`), (2) if none, the ORIGINAL email match, so everything that worked before still works. One `@TestVisible` seam (`contactAccountIdOverride`, null in production).
  - `dealerCreditSummary` LWC: numbers logic unchanged; now shows a clear message instead of `$0.00` when Apex finds no account or errors.
  - NEW `DealerCreditControllerTest` (5 tests). The org had no tests for this class and non-sandbox deploys need 75%.
  - Dry run: **Succeeded**, 3/3 components, 5/5 tests pass, coverage 26/27 lines (96%), Deploy ID `0Afg700000FaKArCAN`. `SimplePOCreditValidatorController` / `dealerCreditCheckoutValidator` NOT touched.
  - Before the real deploy: re-check that the teammate has not modified these files since today 08:45 / 08:48 UTC; after deploy tell the teammate to retrieve before editing, otherwise their next deploy would overwrite this fix.
  ```
  sf project deploy start -o b2bDeploymentOrg --test-level RunSpecifiedTests --tests DealerCreditControllerTest ^
    -m ApexClass:DealerCreditController -m ApexClass:DealerCreditControllerTest ^
    -m LightningComponentBundle:dealerCreditSummary
  ```
- **Follow-up 2026-10-16 – "Used Credit" does not update after an order (NOT deployed yet).**
  - Teammate's flow `Update_Dealer_Credit_Purchase_Order` (Active, v1, record-triggered on OrderSummary *Create*, only when PoNumber is set and `OrderSummary.Credit_Processed_c__c` = false) does `Used = Account.Used + Order.TotalAmount`.
  - All 4 accounts have `Purchase_Order_Used_Credit__c` = **blank (null)**. In a Flow formula `null + number` = null, so the flow keeps writing blank. Evidence the flow runs: Account LastModified equals the OrderSummary create time to the second (Electronics 2026-10-16 05:36:00, Sports 2026-10-15 10:00:39). Start conditions are met (order summaries have PO numbers; flag defaults to false). NOT yet proven with a live test.
  - Fix prepared locally: one line in the flow, `BLANKVALUE({!Get_Dealer_Account.Purchase_Order_Used_Credit__c}, 0) + {!Get_Original_Order.TotalAmount}`. Dry run **Succeeded** `0Afg700000FaOG5CAN` (1/1 Flow, Changed). Baseline copy: `deployment/_base_credit_flow.xml` (delete after deploy).
  - Open decisions for Alen: (1) backfill the used credit for the orders already placed (PO103-PO107)? (2) `Purchase_Order_Used_Credit__c` has scale 0 (no cents, 2098.65 would be stored as 2099), consider scale 2. (3) The flow never gives credit back when an order is cancelled/rejected.
- **✅ DEPLOYED 2026-10-16, Deploy ID `0Afg700000FaRKPCA3`** (3/3). Verified: `Update_Dealer_Credit_Purchase_Order` v2 Active (v1 Obsolete), `Cancellation_Approved_Restores_Credit` v1 Active, Used Credit scale 2. Fresh start done: Used Credit = 0 on all 4 dealer accounts. Temp baseline file deleted. Waiting for Alen's manual test (order, then approve a cancellation).
- **Alen's decisions (2026-10-16):** (1) fresh start = set Used Credit to 0 on the 4 dealer accounts (data change, after deploy); (2) change Used Credit to 2 decimals; (3) give credit back when a cancellation is APPROVED.
  - Bundle prepared (dry run **Succeeded** `0Afg700000FaLmsCAF`, 3/3, not deployed yet):
    - `CustomField:Account.Purchase_Order_Used_Credit__c` scale 0 -> 2 (Available is already scale 2; Limit left alone).
    - `Flow:Update_Dealer_Credit_Purchase_Order` (changed, BLANKVALUE fix above).
    - `Flow:Cancellation_Approved_Restores_Credit` (NEW, Case after-save, when `Cancellation_Decision__c` changes to Approved): if the order summary has a PO number and `Credit_Processed_c__c` = true, Used = max(0, Used - order total), then sets `Credit_Processed_c__c` = false so credit can be returned only once. No fault connector on purpose, so a failure shows an error instead of failing silently.
  - Known gap: approving only closes the Case, it does not change the order status. Not touched.
  - Command: `sf project deploy start -o b2bDeploymentOrg --test-level NoTestRun -m Flow:Update_Dealer_Credit_Purchase_Order -m Flow:Cancellation_Approved_Restores_Credit -m CustomField:Account.Purchase_Order_Used_Credit__c`
  - After deploy: set Used Credit = 0 on `001g700000sjS14AAE`, `001g700000sja5rAAA`, `001g7000010zvaMAAQ`, `001g7000010zxvXAAQ`; delete `deployment/_base_credit_flow.xml`.
- **Quick data fix (no code):** set the Contact email to `testb2b@g10.com`. **Proper code fix (teammate's class):** read the account from the user's own contact (`User.Contact.AccountId`) instead of matching emails, and show errors in the component.

---

## Step 8 – Cancellation approval + admin email + cancellation policy (requested by Alen 2026-10-15)

Requirements: admin approves or rejects a cancellation request; a rejection needs a reason; admin gets an email when a request comes in; a cancellation policy page.

Design decisions (and why):
- **Cases are NOT reassigned to an admin queue.** The buyer owns the Case; `getEligibility` checks for an open request with sharing rules, so moving the owner to a queue could hide the buyer's own request from them. Admin can already see all Cases.
- **Email goes through an Email Alert (template + recipient), not the flow "Send Email" action.** The org rejects the `emailSimple` action on deploy ("We can't find the emailSimple action"), even in a bare test flow. Email Alerts deploy fine.
- Setting the decision closes the Case automatically (flow), which also ends the "open request" state for the buyer. Closing a cancellation Case without a decision is blocked (validation rule).
- The email flow has a fault path: if the email fails, the buyer's request is still saved.
- New items only. The 4-queue routing bundle from Step 6 stays on hold and is NOT part of this.

Items (14 components): Case fields `Cancellation_Decision__c` (Approved/Rejected) and `Rejection_Reason__c` (Text Area 255); validation rules `Rejection_Reason_Required` and `Cancellation_Decision_Before_Close` (both only touch cancellation Cases); permission set `Dealer_Store_Cancellation_Approver` (admin only, NOT buyers); list view `Case.Pending_Cancellation_Requests`; email template `unfiled$public/Cancellation_Request_Admin_Notice`; Email Alert `Case.Cancellation_Request_Admin_Alert` (to user `g10xb2b.14bbfc646462@agentforce.com`, sent as current user) inside `Workflow:Case` (our file contains only this one alert); flows `Cancellation_Request_Admin_Email` (after-save, on Case create with an order) and `Cancellation_Decision_Closes_Case` (before-save, when the decision is set); site page `Order_Cancellation_Policy` + route `Order_Cancellation_Policy__c` (`/order-cancellation-policy`); and a small change to our own LWC `orderCancellationRequest` (adds a "Read the cancellation policy" link next to the checkbox).

Safety checks done: org copy of `orderCancellationRequest` equals the version we deployed in Step 4 (only differences were console encoding of the dash and x characters), so overwriting it is safe. Org has 0 Case workflow rules/alerts, so nothing in the Case workflow is touched. Flows are written as `Active`.

- [x] Dry run (2026-10-15): **Succeeded**, 14/14, 0 errors, Deploy ID `0Afg700000FSnBeCAL`. All `Created`, except LWC `orderCancellationRequest` (`Changed`, ours) and the `Workflow Case` container (`Changed`, only our alert is added).
- [x] Deployed (2026-10-15, Succeeded, 14/14, 0 errors, Deploy ID `0Afg700000FRaWgCAL`)
- [x] Verified (CLI, 2026-10-15): both flows exist with an active version; fields `Cancellation_Decision`, `Rejection_Reason` exist; both validation rules active; Email Alert `Cancellation_Request_Admin_Alert`, email template `Cancellation_Request_Admin_Notice` and permission set `Dealer_Store_Cancellation_Approver` exist; list view `Pending_Cancellation_Requests` exists; policy view + route exist in the site. Not yet done by us: permission set assignment, page layout, site publish.
- [ ] Manual by Alen after deploy: (1) assign permission set `Dealer Store Cancellation Approver` to the admin user; (2) add `Cancellation Decision` and `Rejection Reason` to the Case page layout (Setup > Object Manager > Case > Page Layouts) so the admin can edit them; (3) publish the site; (4) check Setup > Email > Deliverability allows email
- [ ] Tested (manual): submit a request, admin email arrives, set Rejected without a reason (blocked), then with a reason (saves and closes), policy page loads and the link from the form works

```
sf project deploy start -o b2bDeploymentOrg --test-level NoTestRun ^
  -m CustomField:Case.Cancellation_Decision__c -m CustomField:Case.Rejection_Reason__c ^
  -m ValidationRule:Case.Rejection_Reason_Required -m ValidationRule:Case.Cancellation_Decision_Before_Close ^
  -m PermissionSet:Dealer_Store_Cancellation_Approver -m ListView:Case.Pending_Cancellation_Requests ^
  -m "EmailTemplate:unfiled$public/Cancellation_Request_Admin_Notice" -m Workflow:Case ^
  -m Flow:Cancellation_Request_Admin_Email -m Flow:Cancellation_Decision_Closes_Case ^
  -m "DigitalExperience:site/Dealer_Store1.sfdc_cms__view/Order_Cancellation_Policy" ^
  -m "DigitalExperience:site/Dealer_Store1.sfdc_cms__route/Order_Cancellation_Policy__c" ^
  -m LightningComponentBundle:orderCancellationRequest
```

**Polish (2026-10-15):** screenshot showed the policy link jammed into the checkbox sentence ("begins.Read the cancellation policy.") and looking like plain text. Fixed locally: the link is now on its own line under the checkbox (outside the label, so clicking it does not tick the box) and styled blue/underlined. Only our LWC `orderCancellationRequest` (html + css) changed. Dry run: Succeeded, 1/1 `Changed` (ours), Deploy ID `0Afg700000FSoCYCA1`. Real deploy (2026-10-15): **Succeeded**, 1/1 `Changed`, 0 errors, Deploy ID `0Afg700000FSyQPCA1`. Verified by retrieving the LWC back: org html and css contain the new `policy-link`. Still to do: Alen publishes the site and checks the form.

Not covered (say if you want it): emailing the buyer the decision / rejection reason, showing the decision on the site, and actually cancelling the order in the system when approved (today the admin does that by hand). The policy page has no refund or fee rules because nothing in the project defines any.

---

## Step 7 – Manual setup in the org (you)

- [ ] Publish the Dealer Store site
- [ ] Assign permission set `Dealer_Store_Order_Cancellation` to buyer users
- [ ] Web-to-Case default response template = "Support: Case Created (Web Inquiries)"
- [ ] B2B promotions / tiered bulk discounts
- [ ] Add navigation links to the new pages (shared nav menu – coordinate with the team)

---

## Final – Held-back card design (only when you say so)

- [ ] LWC `dealerProductCard`
- [ ] LWC `dealerCardEnhancer`
- [ ] Static resource `DealerCardEnhance`
- [ ] Site view `detail_0ZG` (SHARED – re-compare first)
- [ ] Tested (manual)

---

## Step log (what was run, when, result)


| Date       | Step | Action                                                                                                                                                   | Result                                                                                                                                                                                                                                                                                               |
| ---------- | ---- | -------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 2026-10-05 | 1    | Dry run of 3 Case fields                                                                                                                                 | Succeeded, all 3 would be created, nothing changed in org                                                                                                                                                                                                                                            |
| 2026-10-05 | 1    | Real deploy of 3 Case fields                                                                                                                             | Succeeded, 3 Created. Verified via Tooling API                                                                                                                                                                                                                                                       |
| 2026-10-05 | 1    | Manual test by Alen                                                                                                                                      | Passed, fields found in org. STEP 1 COMPLETE                                                                                                                                                                                                                                                         |
| 2026-10-05 | 2    | Dry run #1 of 3 Apex classes (RunSpecifiedTests)                                                                                                         | FAILED coverage only: OrderCancellationController 32%, ProcurementBenefitsController 0% (need 75%). Compile OK, 5/5 tests pass. Nothing saved                                                                                                                                                        |
| 2026-10-05 | 2    | Probing test-data options (read-only anonymous Apex, rolled back, files deleted)                                                                         | Found: new fields have no FLS yet; OrderSummary can't be inserted directly; ConnectApi creation blocked by missing delivery-group field. Alen chose option B (test seams)                                                                                                                            |
| 2026-10-05 | 2    | Code changes: 3 test seams in 2 controllers, 7 new tests in OrderCancellationControllerTest, new ProcurementBenefitsControllerTest                       | Local only, nothing in org                                                                                                                                                                                                                                                                           |
| 2026-10-05 | 2    | Dry run #2 (4 classes, 2 test classes)                                                                                                                   | Dry run #2 Succeeded: 19/19 tests, coverage 89.2% / 100%. Waiting for Alen to approve the real deploy                                                                                                                                                                                                |
| 2026-10-05 | 2    | Alen approved. Pre-check: 4 class names not in org                                                                                                       | OK, nothing to overwrite                                                                                                                                                                                                                                                                             |
| 2026-10-05 | 2    | Real deploy of 4 Apex classes (same command, no --dry-run)                                                                                               | Succeeded, 4 Created, 19/19 tests, Deploy ID 0Afg700000EKMp7CAH                                                                                                                                                                                                                                      |
| 2026-10-05 | 2    | Verified in org: Tooling API query + `sf apex run test` in the org                                                                                       | 4 classes Active; 19/19 pass; coverage 89% / 100%. Waiting for Alen's manual check                                                                                                                                                                                                                   |
| 2026-10-05 | 2    | Manual test by Alen                                                                                                                                      | Passed, 4 classes found. STEP 2 COMPLETE                                                                                                                                                                                                                                                             |
| 2026-10-05 | 3    | Pre-check: permission set name in org                                                                                                                    | None exist, nothing to overwrite                                                                                                                                                                                                                                                                     |
| 2026-10-05 | 3    | Dry run of `Dealer_Store_Order_Cancellation`                                                                                                             | Succeeded, 1 Created, Deploy ID 0Afg700000EK3gECAT. Nothing saved                                                                                                                                                                                                                                    |
| 2026-10-05 | 3    | Alen chose to add `ProcurementBenefitsController` access; edited permission set file; dry run #2                                                         | Succeeded, 1 Created, Deploy ID 0Afg700000EKQntCAH. Nothing saved                                                                                                                                                                                                                                    |
| 2026-10-05 | 3    | Alen approved. Real deploy of the permission set (same command, no --dry-run)                                                                            | Succeeded, 1 Created, Deploy ID 0Afg700000EKR0nCAH                                                                                                                                                                                                                                                   |
| 2026-10-05 | 3    | Manual test by Alen                                                                                                                                      | Passed. STEP 3 COMPLETE                                                                                                                                                                                                                                                                              |
| 2026-10-05 | 4    | Re-compared `detail_1Os` with the org (fresh retrieve)                                                                                                   | Org copy untouched since 2026-09-17; only diff is our added component. Safe                                                                                                                                                                                                                          |
| 2026-10-05 | 4    | Dry run of LWC `orderCancellationRequest` + page `detail_1Os`                                                                                            | Succeeded, LWC Created, page Changed (expected), Deploy ID 0Afg700000EKUEnCAP. Nothing saved                                                                                                                                                                                                         |
| 2026-10-05 | 4    | Alen approved. Pre-check OK. Real deploy of LWC + page (same command, no --dry-run)                                                                      | Succeeded, LWC Created, page Changed, Deploy ID 0Afg700000EKZrBCAX                                                                                                                                                                                                                                   |
| 2026-10-05 | 4    | Verified: LWC in org; re-retrieved page contains our component. Noted that list-metadata dates are unreliable for site pages                             | Site published by Alen                                                                                                                                                                                                                                                                               |
| 2026-10-05 | 4    | Investigated Add to Cart "unexpected error" (read-only queries: users, buyer groups, entitlements, price books, carts, perms)                            | Setup looks complete; `testb2b@g10.com` has a cart stuck in `Checkout`; org has 0 orders. Blocker for the manual test; see Step 4 section                                                                                                                                                            |
| 2026-10-05 | 4    | Alen assigned the permission set to both buyer users, deleted the stuck cart, reached checkout, got "Something went wrong" + two 422 errors (screenshot) | Assignments verified by query                                                                                                                                                                                                                                                                        |
| 2026-10-05 | 4    | Compared Apex access of the buyer users with all org classes; read the PO credit classes (read-only)                                                     | Buyers lack access to teammates' `SimplePOCreditValidatorController` and `DealerCreditController` (lead, not proven). Need the failing request payload or a debug log to confirm                                                                                                                     |
| 2026-10-05 | 4    | Alen sent the failing request (Network tab) and response                                                                                                 | Failing call = Commerce Checkout API (PUT checkouts), 422, type `/commerce/integrations/tax`. The earlier PO-credit-class lead was WRONG (corrected above)                                                                                                                                           |
| 2026-10-05 | 4    | Read-only check of store tax setup                                                                                                                       | Store tax integration = `Tax__B2B_STOREFRONT__SfPaymentsTax`; 0 tax engines; 0 products with a tax policy; a `Taxes` error row recorded. Likely store tax config gap, not ours. Alen to decide next move                                                                                             |
| 2026-10-05 | 4    | Alen chose to investigate further. Read-only: tax objects, store integration row, checkout flows, payment gateways, Setup Audit Trail (30 days)          | Tax integration row modified 12:37 IST by the shared login (not audited). No tax setup anywhere in the audit trail. Others are changing things in the org today (see Step 4 notes). Root cause still unconfirmed; a debug log or the Store > Integrations screen is the next step                    |
| 2026-10-05 | 4    | Alen sent a screenshot of Store > Integrations > Taxes; I checked tax objects in the org (read-only)                                                     | Provider = Salesforce Tax Service, Tax Policy ID blank, policy exists but 0 rates / 0 geo configs / 0 products with a policy: tax setup started 09-24 but unfinished. Likely root cause. Suggested first try: set Tax Policy ID = `1Tpg7000000DlsLCAS` (store-wide, agree with team). Not done by us |
| 2026-10-05 | 3    | (earlier) Verified in org by querying permission tables                                                                                                  | 2 classes, Case create+read, 9 fields OK (Case.Status not tracked by Salesforce). Waiting for Alen's manual check                                                                                                                                                                                    |


