import { LightningElement, wire } from 'lwc';

import {
    CartItemsAdapter,
    addItemToCart,
    updateItemInCart,
    deleteItemFromCart
} from 'commerce/cartApi';

import analyzeCartForCheckout from '@salesforce/apex/CheckoutValidationController.analyzeCartForCheckout';


export default class CheckoutInventoryAssistant extends LightningElement {


    // ==========================================
    // Component State
    // ==========================================

    cartItems = [];

    loading = false;

    error;

    showInventoryResolution = false;

    analysisResult;

    selectedOption;

    showRecommendations = false;


    // ==========================================
    // Get Current Cart
    // ==========================================

    @wire(CartItemsAdapter)
    wiredCartItems({ data, error }) {

        if (data) {

            console.log(
                '========== CART DATA =========='
            );

            console.log(
                JSON.stringify(data, null, 2)
            );

            this.cartItems =
                data.cartItems || [];

            console.log(
                'Cart Item Count:',
                this.cartItems.length
            );


            // Reset inventory UI when cart becomes empty

            if (this.cartItems.length === 0) {

                this.showInventoryResolution = false;

                this.analysisResult = undefined;

                this.selectedOption = undefined;

                this.showRecommendations = false;

                this.error = undefined;
            }


        } else if (error) {

            console.error(
                'Error loading cart:',
                error
            );

            console.error(
                'Cart Error JSON:',
                JSON.stringify(error)
            );

            this.error = error;
        }
    }


    // ==========================================
    // Checkout Button
    // ==========================================

    async handleCheckout() {

        this.loading = true;

        this.error = undefined;

        this.showInventoryResolution = false;

        this.selectedOption = undefined;

        this.showRecommendations = false;


        try {

            if (
                !this.cartItems ||
                this.cartItems.length === 0
            ) {

                throw new Error(
                    'Cart is empty.'
                );
            }


            // ==========================================
            // Convert Cart Items
            // ==========================================

            const apexCartItems =
                this.cartItems
                    .map(item => {

                        const cartItem =
                            item.cartItem || item;


                        // Dynamic Product ID from Cart

                        const productId =
                            cartItem.productId ||
                            cartItem.productDetails?.productId ||
                            item.productId ||
                            item.productDetails?.productId;


                        // Cart Item ID

                        const cartItemId =
                            cartItem.id ||
                            cartItem.cartItemId ||
                            item.cartItemId ||
                            item.id;


                        // Quantity

                        const quantity =
                            cartItem.quantity ||
                            item.quantity;


                        return {

                            productId: productId,

                            cartItemId: cartItemId,

                            requestedQuantity:
                                Number(quantity)

                        };

                    })
                    .filter(item =>
                        item.productId &&
                        item.requestedQuantity > 0
                    );


            console.log(
                '========== DATA SENT TO APEX =========='
            );

            console.log(
                JSON.stringify(
                    apexCartItems,
                    null,
                    2
                )
            );


            if (
                apexCartItems.length === 0
            ) {

                throw new Error(
                    'Could not read valid products from the cart.'
                );
            }


            // ==========================================
            // Call Apex
            // ==========================================

            const result =
                await analyzeCartForCheckout({

                    cartItems:
                        apexCartItems

                });


            console.log(
                '========== APEX RESPONSE =========='
            );

            console.log(
                JSON.stringify(
                    result,
                    null,
                    2
                )
            );


            this.analysisResult = result;


            // ==========================================
            // Inventory Problem
            // ==========================================

            if (
                result &&
                result.requiresInventoryResolution
            ) {

                console.log(
                    'INVENTORY SHORTAGE FOUND'
                );

                this.showInventoryResolution = true;

            } else {

                console.log(
                    'NO INVENTORY SHORTAGE FOUND'
                );

                console.log(
                    'Proceeding directly to checkout.'
                );
                window.location.assign('/dealerstore/checkout');


            }


        } catch (error) {

            console.error(
                'Checkout validation error:',
                error
            );

            console.error(
                'Checkout validation error JSON:',
                JSON.stringify(error)
            );

            this.error =
                error?.body?.message ||
                error?.message ||
                'Unable to validate cart.';

        } finally {

            this.loading = false;
        }
    }


    // ==========================================
    // Continue With Available Quantity
    // ==========================================

    handleContinueAvailable() {

        this.selectedOption =
            'available';

        this.showRecommendations = false;

        console.log(
            'Selected: Continue with available quantity'
        );

        console.log(
            'Original quantity:',
            this.originalProduct?.availableQuantity
        );
    }


    // ==========================================
    // Use Alternative Product
    // ==========================================

    handleUseAlternative() {

        this.selectedOption =
            'alternative';

        this.showRecommendations =
            !this.showRecommendations;

        console.log(
            'Selected: Use alternative product'
        );

        console.log(
            'Original quantity:',
            this.originalProduct?.availableQuantity
        );

        console.log(
            'Alternative quantity:',
            this.alternativeProduct?.quantityToAdd
        );
    }
    handleUseAlternative() {

        this.selectedOption = 'alternative';

        this.showRecommendations =
            !this.showRecommendations;

        console.log(
            'Selected: Use alternative product'
        );

        console.log(
            'Original quantity:',
            this.originalProduct?.availableQuantity
        );

        console.log(
            'Alternative quantity:',
            this.alternativeProduct?.quantityToAdd
        );
    }

    // ==========================================
    // ACTUAL CART UPDATE
    // ==========================================

    async handleContinue() {

        if (!this.selectedOption) {

            return;
        }


        if (!this.originalProduct) {

            this.error =
                'Original product information is missing.';

            return;
        }


        this.loading = true;

        this.error = undefined;


        try {

            // ==========================================
            // Find Original Cart Item
            // ==========================================

            const originalCartItem =
                this.cartItems.find(item => {

                    const cartItem =
                        item.cartItem || item;

                    return (
                        cartItem.productId ===
                        this.originalProduct.productId
                    );

                });


            if (!originalCartItem) {

                throw new Error(
                    'Original product was not found in the cart.'
                );
            }


            const cartItem =
                originalCartItem.cartItem ||
                originalCartItem;


            const cartItemId =
                cartItem.cartItemId ||
                cartItem.id ||
                originalCartItem.cartItemId ||
                originalCartItem.id;


            if (!cartItemId) {

                throw new Error(
                    'Original cart item ID could not be determined.'
                );
            }


            const availableQuantity =
                Number(
                    this.originalProduct.availableQuantity || 0
                );


            // ==========================================
            // OPTION 1
            // Continue With Available Quantity
            // ==========================================

            if (
                this.selectedOption ===
                'available'
            ) {

                console.log(
                    '========== UPDATING ORIGINAL CART ITEM =========='
                );

                console.log(
                    'Cart Item ID:',
                    cartItemId
                );

                console.log(
                    'New Quantity:',
                    availableQuantity
                );


                if (availableQuantity > 0) {

                    await updateItemInCart(
                        cartItemId,
                        availableQuantity
                    );

                } else {

                    await deleteItemFromCart(
                        cartItemId
                    );
                }


                console.log(
                    'Original cart item updated.'
                );
            }


            // ==========================================
            // OPTION 2
            // Use Alternative
            // ==========================================

            if (
                this.selectedOption ===
                'alternative'
            ) {

                if (!this.alternativeProduct) {

                    throw new Error(
                        'Alternative product is not available.'
                    );
                }


                const alternativeProductId =
                    this.alternativeProduct.productId;


                const alternativeQuantity =
                    Number(
                        this.alternativeProduct.quantityToAdd || 0
                    );


                if (
                    !alternativeProductId ||
                    alternativeQuantity <= 0
                ) {

                    throw new Error(
                        'Alternative product information is invalid.'
                    );
                }


                console.log(
                    '========== UPDATING CART =========='
                );

                console.log(
                    'Original Product:',
                    this.originalProduct.productCode
                );

                console.log(
                    'Original Available:',
                    availableQuantity
                );

                console.log(
                    'Alternative Product:',
                    this.alternativeProduct.productCode
                );

                console.log(
                    'Alternative Quantity:',
                    alternativeQuantity
                );


                // ------------------------------------------
                // First update/remove original product
                // ------------------------------------------

                if (availableQuantity > 0) {

                    console.log(
                        'Updating original product to:',
                        availableQuantity
                    );

                    await updateItemInCart(
                        cartItemId,
                        availableQuantity
                    );

                } else {

                    console.log(
                        'Original inventory is 0.'
                    );

                    console.log(
                        'Removing original product.'
                    );

                    await deleteItemFromCart(
                        cartItemId
                    );
                }


                // ------------------------------------------
                // Add Alternative Product
                // ------------------------------------------

                console.log(
                    'Adding alternative product...'
                );

                await addItemToCart(
                    alternativeProductId,
                    alternativeQuantity
                );


                console.log(
                    'Alternative product added.'
                );
            }


            // ==========================================
            // Cart Updated Successfully
            // ==========================================

            console.log(
                '========== CART UPDATE COMPLETE =========='
            );


            // Close inventory UI

            this.showInventoryResolution =
                false;

            this.analysisResult =
                undefined;

            this.selectedOption =
                undefined;

            this.showRecommendations =
                false;


            console.log(
                'Cart should now contain the updated quantities.'
            );


        } catch (error) {

            console.error(
                'Cart update error:',
                error
            );

            console.error(
                'Cart update error JSON:',
                JSON.stringify(error)
            );


            this.error =
                error?.body?.message ||
                error?.message ||
                'Unable to update the cart.';

        } finally {

            this.loading = false;
        }
    }


    // ==========================================
    // Getters
    // ==========================================

    get originalProduct() {

        return this.analysisResult?.originalProduct;
    }


    get alternativeProduct() {

        return this.analysisResult?.alternativeProduct;
    }


    get specificationComparison() {

        return (
            this.analysisResult?.specificationComparison ||
            []
        );
    }


    get hasAlternative() {

        return !!this.alternativeProduct;
    }


    get hasAvailableQuantity() {

        return (
            this.originalProduct &&
            Number(
                this.originalProduct.availableQuantity
            ) > 0
        );
    }


    get showNoAlternativeMessage() {

        return (
            this.originalProduct &&
            Number(
                this.originalProduct.availableQuantity
            ) === 0 &&
            !this.hasAlternative
        );
    }


    get hasCartItems() {

        return (
            this.cartItems &&
            this.cartItems.length > 0
        );
    }


    get availableOptionLabel() {

        if (!this.originalProduct) {

            return 'Continue with Available Quantity';
        }

        return `Continue with ${this.originalProduct.availableQuantity}`;
    }


    get alternativeOptionLabel() {

        if (!this.alternativeProduct) {

            return 'Use Alternative';
        }


        const availableQuantity =
            Number(
                this.originalProduct?.availableQuantity || 0
            );


        const alternativeQuantity =
            Number(
                this.alternativeProduct.quantityToAdd || 0
            );


        if (availableQuantity === 0) {

            return `Use ${alternativeQuantity} Alternative`;
        }


        return `Use ${availableQuantity} + ${alternativeQuantity} Alternative`;
    }


    get recommendationToggleLabel() {

        return this.showRecommendations
            ? '▲'
            : '▼';
    }


    get isAvailableSelected() {

        return (
            this.selectedOption ===
            'available'
        );
    }


    get isAlternativeSelected() {

        return (
            this.selectedOption ===
            'alternative'
        );
    }


    get canContinue() {

        return (
            !this.loading &&
            (
                this.isAvailableSelected ||
                this.isAlternativeSelected
            )
        );
    }

}