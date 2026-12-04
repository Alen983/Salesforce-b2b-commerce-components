import { LightningElement, wire } from 'lwc';
import { CheckoutComponentBase } from 'commerce/checkoutApi';
import { CartSummaryAdapter } from 'commerce/cartApi';

import getDealerCredit from '@salesforce/apex/DealerCreditController.getDealerCredit';

export default class DealerCreditCheckoutValidator extends CheckoutComponentBase {

    cartId;
    cartTotal;
    availableCredit;

    @wire(CartSummaryAdapter)
    wiredCartSummary({ data, error }) {
        if (data) {
            this.cartId = data.cartId;
            this.cartTotal = data.grandTotalAmount ? parseFloat(data.grandTotalAmount) : 0;
        } else if (error) {
            this.cartId = undefined;
            this.cartTotal = undefined;
        }
    }

    @wire(getDealerCredit)
    wiredDealerCredit({ data, error }) {
        if (data) {
            this.availableCredit = data.Purchase_Order_Available_Credit__c;
        } else if (error) {
            this.availableCredit = undefined;
        }
    }

    get isCreditExceeded() {
        if (
            this.cartTotal === undefined ||
            this.cartTotal === null ||
            this.availableCredit === undefined ||
            this.availableCredit === null
        ) {
            return false;
        }
        return this.cartTotal > this.availableCredit;
    }

    get formattedCartTotal() {
        if (this.cartTotal === undefined || this.cartTotal === null) {
            return '$0.00';
        }
        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD'
        }).format(this.cartTotal);
    }

    get formattedAvailableCredit() {
        if (this.availableCredit === undefined || this.availableCredit === null) {
            return '$0.00';
        }
        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD'
        }).format(this.availableCredit);
    }

    async stageAction(checkoutStage) {
        // Always return true to let the checkout proceed smoothly.
        // Backend flow will process approvals/alerts if credit is exceeded.
        return true;
    }
}