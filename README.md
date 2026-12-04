# Salesforce B2B Commerce Components

<p align="center">
  <img width="500" height="350" src="cover-github.gif.gif">
</p>

**Site:** [alen983.github.io/Salesforce-b2b-commerce-components-website](https://alen983.github.io/Salesforce-b2b-commerce-components-website/)

- Drag-and-drop **Lightning Web Components** for B2B Commerce Experience Cloud sites
- Built for **dealer purchasing**: PO credit, order cancellation, recurring orders, contract buying, and catalog UX
- Drop onto pages in **Experience Builder** (storefront) or **App Builder** (admin Case actions)
- **No custom page coding** required for placement

---

## How to use (Experience Builder)

1. Deploy this project (or the components you need) to your org.
2. Open your B2B site → **Experience Builder**.
3. Open a page (Home, Product Detail, Order Detail, My Account, Checkout, etc.).
4. From the components panel, search by **Master Label** below.
5. Drag onto the canvas → set properties (if any) → **Publish**.

> Most storefront components target `lightningCommunity__Page` / `lightningCommunity__Default`.  
> **Cancellation Decision** is for Salesforce **Lightning Record Pages** (Case) in App Builder.

---

## Component catalog

### Purchase order credit

| Component | Builder label | Drop on | What it does |
|-----------|---------------|---------|--------------|
| `dealerCreditSummary` | Dealer Credit Summary | My Account, Home, Checkout | Shows the logged-in dealer’s **credit limit**, **used**, and **available** PO credit. |
| `dealerCreditCheckoutValidator` | Dealer Credit Checkout Validator | Checkout | Loads the same credit picture at checkout so buyers see remaining capacity before placing a PO order. |

**Backed by:** `DealerCreditController` + Account fields (`Purchase_Order_Credit_Limit__c`, `Used`, `Available`). Flows update/restore used credit on PO order create and approved cancellation.

---

### Order cancellation (buyer + admin)

| Component | Builder label | Drop on | What it does |
|-----------|---------------|---------|--------------|
| `orderCancellationRequest` | Order Cancellation Request | Order Summary **detail** | Buyer requests cancellation: eligibility check, reason picklist, comments, policy link, pending/success banners. Creates a Case with order + product context. |
| `caseCancellationDecision` | Case Cancellation Decision | **Case** Lightning record page | Admin **Approve / Reject** with rejection reason. Wires into Case status + credit-restore automation. |

**Property:** `orderCancellationRequest.orderSummaryId` — bind to `{!Route.recordId}` on the order detail page.

**Backed by:** `OrderCancellationController`, cancellation Case fields, email + credit-restore flows.

---

### Recurring orders

| Component | Builder label | Drop on | What it does |
|-----------|---------------|---------|--------------|
| `recurOrder` | Recur Order | My Orders / Order History | Lists recent order summaries and launches the **recur screen flow** for the selected order. |
| `upcomingDeliveries` | Upcoming Deliveries | My Account, Home | Shows **upcoming recurring deliveries** grouped by frequency, with product name, qty, price, and next delivery date. |

**Backed by:** Commerce `OrdersAdapter`, `RecurringOrderController`, `Recurring_Contract__c` / line items, `B2B_Screen_Enhanced` flow.

---

### Contract store / negotiated buying

| Component | Builder label | Drop on | What it does |
|-----------|---------------|---------|--------------|
| `myCompany` | My Company | Account / contract pages | Company profile context for the buyer’s account. |
| `accountSummary` | Account Summary | My Account | Compact account summary for the logged-in buyer. |
| `contractAccess` | Contract Access | Contract experience pages | Shows whether the buyer has contract access and related status. |
| `contractStatusCard` | Contract Status Card | Contract / My Account | Card view of the buyer’s active contract. |
| `contractUsage` | Contract Usage | Contract pages | Usage against the contract. |
| `contractProductCatalog` | Contract Product Catalog | Contract catalog pages | Catalog of products available under the contract. |
| `contractProductInfo` | Contract Product Info | Product / contract pages | Checks whether a product is covered by the contract. |
| `contractProductPrice` | Contract Product Price | Product detail | Contract-specific pricing for a product (`recordId`). |
| `recentOrders` | Recent Orders | My Account / Home | Recent orders for the contract buyer context. |

**Backed by:** `ContractStoreController`.

---

### Catalog, launch & checkout assist

| Component | Builder label | Drop on | What it does |
|-----------|---------------|---------|--------------|
| `procurementBenefits` | Procurement Benefits | Benefits / loyalty page | Tiered spend benefits (Basic / Premium / Elite): current tier, spend, savings, progress toward next tier. |
| `productSpecifications` | Product Specifications | Product detail | Renders structured product specifications for the current product. |
| `productLaunchStatus` | Product Launch Status | Product detail | Early-access / launch countdown and exclusive release messaging. |
| `checkoutInventoryAssistant` | Checkout Inventory Assistant | Cart / Checkout | Analyzes cart inventory, surfaces shortages, and helps resolve with alternatives / quantity fixes. |
| `dealerProductCard` | Dealer Product Card | Category / search results | Storefront **product card** for grids (bind `item` from the product data provider). |
| `dealerCardEnhancer` | Dealer Card Enhancer | Category / search layouts | Enhances product card presentation on commerce listing pages. |

**Backed by:** `ProcurementBenefitsController`, `ProductSpecificationController`, `ProductLaunchStatusController`, `CheckoutValidationController` (+ cart APIs).

---

## Suggested page placements

| Page | Drop these |
|------|------------|
| **Home / My Account** | Credit Summary, Upcoming Deliveries, Recent Orders, Account Summary, Procurement Benefits |
| **Order Summary detail** | Order Cancellation Request |
| **Order History** | Recur Order |
| **Product detail** | Product Specs, Launch Status, Contract Product Info/Price |
| **Cart / Checkout** | Credit Checkout Validator, Inventory Assistant |
| **Contract store pages** | Access, Status, Usage, Catalog, Pricing |
| **Case record (internal)** | Cancellation Decision |

---

## What’s in the repo (beyond LWCs)

- Matching **Apex** controllers + tests  
- **Flows** (PO credit update/restore, cancellation email, Case close, recur setup)  
- **Custom fields/objects** (credit, cancellation Case fields, recurring contracts)  
- **Permission sets** (order cancellation, cancellation approver, recurring orders)  
- **Experience Cloud** metadata for Dealer Store / Contract Store  

Commerce *data* (Web Store, Buyer Groups, catalogs, price books) stays in the org — not in Git.

---

## Deploy

```bash
sf org login web -a yourOrgAlias
sf project deploy start -o yourOrgAlias --source-dir force-app
```

For a smaller deploy, deploy only the `lwc/` + Apex + objects/permsets for the feature set you need, then place components in Builder.

Auth under `.sf/` / `.sfdx/` is gitignored — never commit tokens or keys.

---

## Feature map (quick)

```
Buyer storefront          Admin Salesforce
─────────────────────     ─────────────────
Credit Summary            Case Cancellation Decision
Cancel Request     ──►    Approve / Reject (+ credit restore)
Recur Order        ──►    Recurring Contract records
Upcoming Deliveries
Contract catalog/price
Procurement tiers
Launch / Specs / Inventory assist
```

Built for teams that want **B2B Commerce controls on a dealer site** without rebuilding the same LWCs every time — **search → drag → publish**.
