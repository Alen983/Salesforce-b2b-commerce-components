import { LightningElement, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import getProductSpecifications from '@salesforce/apex/ProductSpecificationController.getProductSpecifications';

export default class ProductSpecifications extends LightningElement {
    specifications = [];
    productId;
    error;

    @wire(CurrentPageReference)
    getPageReference(pageRef) {
        if (pageRef) {
            console.log('Current Page Reference:', JSON.stringify(pageRef));

            // Try standard record ID locations first
            let id =
                pageRef.attributes?.recordId ||
                pageRef.state?.recordId ||
                pageRef.state?.productId;

            // Fallback: Extract Product ID from storefront URL
            if (!id) {
                const pathSegments = window.location.pathname.split('/');

                id = pathSegments.find(segment =>
                    /^01t[a-zA-Z0-9]{12}([a-zA-Z0-9]{3})?$/.test(segment)
                );
            }

            console.log('Extracted Product ID:', id);

            if (id && id !== this.productId) {
                this.productId = id;
                this.loadSpecifications();
            } else if (!id) {
                console.error('Product ID could not be extracted.');
                this.specifications = [];
            }
        }
    }

    loadSpecifications() {
        console.log('Loading specifications for:', this.productId);

        getProductSpecifications({
            productId: this.productId
        })
        .then(result => {
            console.log('Specifications returned:', JSON.stringify(result));

            this.specifications = result || [];
            this.error = undefined;
        })
        .catch(error => {
            console.error('Error loading specifications:', JSON.stringify(error));

            this.error = error;
            this.specifications = [];
        });
    }
}