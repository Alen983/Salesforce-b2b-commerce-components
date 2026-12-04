import { LightningElement, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';

import checkProductContract
    from '@salesforce/apex/ContractStoreController.checkProductContract';

export default class ContractProductInfo extends LightningElement {

    productId;
    productInfo;
    error;
    loading = false;
    noProductContext = true;

    @wire(CurrentPageReference)
    wiredPageRef(pageRef) {
        this.resolveProductContext(pageRef);
    }

    connectedCallback() {
        this.resolveProductContext();
    }

    resolveProductContext(pageRef) {
        try {
            const path =
                (typeof window !== 'undefined' && window.location
                    ? window.location.pathname
                    : '') || '';

            const stateId =
                pageRef?.state?.recordId ||
                pageRef?.attributes?.recordId ||
                null;

            const parts = path.split('/').filter(Boolean);
            const lastPart = parts.length ? parts[parts.length - 1] : null;

            let foundId = null;

            if (stateId && this.isSalesforceId(stateId)) {
                foundId = stateId;
            } else if (lastPart && this.isSalesforceId(lastPart)) {
                foundId = lastPart;
            }

            if (foundId) {
                if (this.productId !== foundId) {
                    this.productId = foundId;
                    this.noProductContext = false;
                    this.loadProductContract();
                }
                return;
            }

            this.productId = undefined;
            this.productInfo = undefined;
            this.error = undefined;
            this.loading = false;
            this.noProductContext = true;
        } catch (e) {
            this.loading = false;
            this.noProductContext = false;
            this.error = 'Unable to determine the current product.';
        }
    }

    isSalesforceId(value) {
        if (!value) {
            return false;
        }
        return /^[a-zA-Z0-9]{15}(?:[a-zA-Z0-9]{3})?$/.test(value);
    }

    loadProductContract() {
        this.loading = true;
        this.error = undefined;
        this.productInfo = undefined;

        checkProductContract({ productId: this.productId })
            .then((result) => {
                this.productInfo = result;
                this.error = undefined;
            })
            .catch((error) => {
                this.productInfo = undefined;
                this.error =
                    error?.body?.message || 'Unable to verify contract.';
            })
            .finally(() => {
                this.loading = false;
            });
    }

    get covered() {
        return this.productInfo?.covered === true;
    }

    get notCovered() {
        return this.productInfo && this.productInfo.covered === false;
    }

    get showEmptyContext() {
        return (
            this.noProductContext &&
            !this.loading &&
            !this.error &&
            !this.productInfo
        );
    }
}