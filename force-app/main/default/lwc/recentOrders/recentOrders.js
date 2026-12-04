import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

import getRecentOrders
    from '@salesforce/apex/ContractStoreController.getRecentOrders';

const MAX_VISIBLE = 5;

export default class RecentOrders extends NavigationMixin(LightningElement) {

    allOrders = [];
    error;

    @wire(getRecentOrders)
    wiredOrders({ data, error }) {
        if (data) {
            this.allOrders = data.map((order) => ({
                ...order,
                statusClass: this.getStatusClass(order.status)
            }));
            this.error = undefined;
        }

        if (error) {
            this.allOrders = [];
            this.error =
                error?.body?.message ||
                'Unable to load orders.';
        }
    }

    get orders() {
        return this.allOrders.slice(0, MAX_VISIBLE);
    }

    get hasOrders() {
        return this.orders.length > 0;
    }

    get showViewMore() {
        // Always offer the full order list from Contract Info.
        return this.hasOrders;
    }

    getStatusClass(status) {
        if (!status) {
            return 'status-badge';
        }

        const value = status.toLowerCase();

        if (
            value.includes('activate') ||
            value.includes('complete') ||
            value.includes('ship')
        ) {
            return 'status-badge success';
        }

        if (
            value.includes('cancel') ||
            value.includes('reject')
        ) {
            return 'status-badge error-badge';
        }

        return 'status-badge warning-badge';
    }

    getSiteBasePath() {
        const parts = (window.location.pathname || '')
            .split('/')
            .filter(Boolean);
        return parts.length ? `/${parts[0]}` : '';
    }

    handleViewOrders() {
        window.location.href = `${this.getSiteBasePath()}/OrderSummary`;
    }

    handleOrderClick(event) {
        const recordId = event.currentTarget.dataset.id;
        if (!recordId) {
            this.handleViewOrders();
            return;
        }

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId,
                objectApiName: 'Order',
                actionName: 'view'
            }
        });
    }
}