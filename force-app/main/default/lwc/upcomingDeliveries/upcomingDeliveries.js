import { LightningElement, wire } from 'lwc';
import getUpcomingDeliveries from '@salesforce/apex/RecurringOrderController.getUpcomingDeliveries';

export default class UpcomingDeliveries extends LightningElement {
    orderGroups = [];
    error;

    @wire(getUpcomingDeliveries)
    wiredDeliveries({ data, error }) {
        if (data) {
            this.orderGroups = data.map(group => ({
                contractId: group.contractId,
                frequency: group.frequency || 'N/A',
                status: group.status,
                lineItems: (group.lineItems || []).map(item => ({
                    id: item.id,
                    productName: item.productName || 'Unknown Product',
                    quantity: item.quantity,
                    price: item.price,
                    nextDelivery: item.nextDelivery
                }))
            }));
            this.error = undefined;
        } else if (error) {
            console.error('UPCOMING DELIVERIES ERROR:', JSON.stringify(error));
            this.error = error;
            this.orderGroups = [];
        }
    }
}