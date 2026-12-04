# Salesforce B2B Procurement Ops

Salesforce DX project for B2B Commerce procurement operations: PO credit controls, order cancellation (buyer + admin approve/reject), recurring orders, contract catalog components, and related Experience Cloud site metadata.

## What’s included

- Apex + LWC for credit, cancellation, recurring orders, contracts, product specs/launch
- Flows for credit update/restore, cancellation email, recur setup
- Custom objects/fields (recurring contracts, cancellation Case fields, PO credit on Account)
- Dealer Store / Contract Store Experience metadata
- Permission sets for cancellation and recurring orders

## Local setup

```bash
sf org login web -a b2bDeploymentOrg
sf project deploy start -o b2bDeploymentOrg -x manifest/retrieve-all-dealerstore.xml
```

Auth files under `.sf/` / `.sfdx/` are gitignored — never commit tokens or keys.
