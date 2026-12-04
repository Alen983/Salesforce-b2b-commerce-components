public without sharing class BusinessContextBuilder {

    public static Map<String, Object> buildBusinessContext(
        Id productId,
        Integer requestedQuantity
    ) {

        Map<String, Object> businessContext =
            new Map<String, Object>();

        Map<String, Object> requestedProduct =
            buildRequestedProduct(
                productId,
                requestedQuantity
            );

        List<Object> candidateProducts =
            buildCandidateProducts(productId);

        businessContext.put(
            'requestedProduct',
            requestedProduct
        );

        businessContext.put(
            'candidateProducts',
            candidateProducts
        );

        return businessContext;
    }


    // ==========================================
    // REQUESTED PRODUCT
    // ==========================================

    private static Map<String, Object> buildRequestedProduct(
        Id productId,
        Integer requestedQuantity
    ) {

        Product2 product = [
            SELECT ProductCode
            FROM Product2
            WHERE Id = :productId
            LIMIT 1
        ];

        Integer availableQuantity =
            InventoryService.getAvailableInventory(
                product.ProductCode
            );

        if (availableQuantity == null) {
            availableQuantity = 0;
        }

        Integer shortageQuantity =
            requestedQuantity - availableQuantity;

        if (shortageQuantity < 0) {
            shortageQuantity = 0;
        }

        Map<String, Object> requestedProduct =
            buildProduct(
                productId,
                availableQuantity
            );

        requestedProduct.put(
            'requestedQuantity',
            requestedQuantity
        );

        requestedProduct.put(
            'availableQuantity',
            availableQuantity
        );

        requestedProduct.put(
            'shortageQuantity',
            shortageQuantity
        );

        return requestedProduct;
    }
/*
    // ==========================================
    // TEMPORARY MULTI-CANDIDATE VERSION
    //
    // ProductCategoryProduct is bypassed for now.
    //
    // We temporarily provide Product Codes.
    // Inventory and product details are still
    // fetched dynamically.
    // ==========================================

    private static List<Object> buildCandidateProducts(
        Id productId
    ) {

        List<Object> candidateProducts =
            new List<Object>();


        // ==========================================
        // TEMPORARY TEST CANDIDATE PRODUCTS
        // ==========================================

        List<String> candidateProductCodes =
            new List<String>{
                'MW001',
                'MW002',
                'MW003',
                'MW004',
                'MW005'
            };


        // ==========================================
        // Find Product2 records
        // ==========================================

        List<Product2> products = [
            SELECT
                Id,
                ProductCode
            FROM Product2
            WHERE ProductCode IN :candidateProductCodes
        ];


        // ==========================================
        // Build Candidate Products
        // ==========================================

        for (Product2 product : products) {


            // Never allow requested product
            // to become its own alternative.

            if (product.Id == productId) {
                continue;
            }


            // ==========================================
            // Get ACTUAL inventory
            // ==========================================

            Integer inventory =
                InventoryService.getAvailableInventory(
                    product.ProductCode
                );


            // Only send products that have inventory.

            if (
                inventory != null &&
                inventory > 0
            ) {

                candidateProducts.add(
                    buildProduct(
                        product.Id,
                        inventory
                    )
                );
            }
        }


        return candidateProducts;
    }
*/

    // ==========================================
    // ORIGINAL VERSION
    //
    // KEEP COMMENTED FOR NOW.
    //
    // Uncomment this version when Salesforce
    // wants to reproduce the original
    // ProductCategoryProduct issue.
    // ==========================================


    private static List<Object> buildCandidateProducts(
        Id productId
    ) {

        List<Object> candidateProducts =
            new List<Object>();


        ProductCategoryProduct currentCategory = [
            SELECT ProductCategoryId
            FROM ProductCategoryProduct
            WHERE ProductId = :productId
            LIMIT 1
        ];


        List<ProductCategoryProduct> categoryProducts = [
            SELECT
                ProductId,
                Product.ProductCode
            FROM ProductCategoryProduct
            WHERE ProductCategoryId =
                :currentCategory.ProductCategoryId
            AND ProductId != :productId
        ];


        for (
            ProductCategoryProduct categoryProduct :
            categoryProducts
        ) {

            Integer inventory =
                InventoryService.getAvailableInventory(
                    categoryProduct.Product.ProductCode
                );


            if (inventory != null && inventory > 0) {

                candidateProducts.add(
                    buildProduct(
                        categoryProduct.ProductId,
                        inventory
                    )
                );
            }
        }


        return candidateProducts;
    }



    // ==========================================
    // BUILD PRODUCT
    // ==========================================

    private static Map<String, Object> buildProduct(
        Id productId,
        Integer inventory
    ) {

        Map<String, Object> productMap =
            new Map<String, Object>();


        Product2 product = [
            SELECT
                Id,
                Name,
                ProductCode,
                Description
            FROM Product2
            WHERE Id = :productId
            LIMIT 1
        ];


        // ==========================================
        // GET PRICE
        // ==========================================

        Decimal price = 0;


        List<PricebookEntry> pricebookEntries = [
            SELECT
                UnitPrice
            FROM PricebookEntry
            WHERE Product2Id = :productId
            AND Pricebook2.Name =
                'Dealer Store Price Book'
            LIMIT 1
        ];


        if (!pricebookEntries.isEmpty()) {

            price =
                pricebookEntries[0].UnitPrice;
        }


        // ==========================================
        // PRODUCT DETAILS
        // ==========================================

        productMap.put(
            'productId',
            product.Id
        );

        productMap.put(
            'productName',
            product.Name
        );

        productMap.put(
            'productCode',
            product.ProductCode
        );

        productMap.put(
            'description',
            product.Description
        );

        productMap.put(
            'price',
            price
        );

        productMap.put(
            'availableQuantity',
            inventory
        );


        // ==========================================
        // PRODUCT SPECIFICATIONS
        // ==========================================

        productMap.put(
            'specifications',
            buildSpecifications(productId)
        );


        return productMap;
    }


    // ==========================================
    // BUILD SPECIFICATIONS
    // ==========================================

    private static Map<String, String> buildSpecifications(
        Id productId
    ) {

        Map<String, String> specifications =
            new Map<String, String>();


        for (
            Product_Specification__c specification :
            [
                SELECT
                    Specification__r.Name,
                    Specification_Value__c
                FROM Product_Specification__c
                WHERE Product__c = :productId
            ]
        ) {

            specifications.put(
                specification.Specification__r.Name,
                specification.Specification_Value__c
            );
        }


        return specifications;
    }
}