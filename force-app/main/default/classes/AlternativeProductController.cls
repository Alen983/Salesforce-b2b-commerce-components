public with sharing class AlternativeProductController {

    @AuraEnabled(cacheable=false)
    public static String getAIRecommendation(Id productId) {

        Integer requestedQuantity = 80;

        Map<String, Object> context =
            BusinessContextBuilder.buildBusinessContext(
                productId,
                requestedQuantity
            );

        return EinsteinService.getRecommendations(context);
    }

    @AuraEnabled(cacheable=true)
    public static void getAlternativeProducts(Id productId) {

        if (productId == null) {
            throw new AuraHandledException('Product Id cannot be null.');
        }

        // Get current product category
        Id categoryId = getCurrentProductCategory(productId);

        // Get candidate products
        List<ProductCategoryProduct> candidateProducts =
            getCandidateProducts(categoryId, productId);

        System.debug('Candidate Products Count: ' + candidateProducts.size());

        // Display candidate products with inventory
        for (ProductCategoryProduct product : candidateProducts) {

            Integer inventory =
                InventoryService.getAvailableInventory(product.Product.ProductCode);

            System.debug('-----------------------------------');
            System.debug('Product Name : ' + product.Product.Name);
            System.debug('Product Code : ' + product.Product.ProductCode);
            System.debug('Inventory    : ' + inventory);
        }

        // Current Product Specifications
        List<Product_Specification__c> currentSpecifications =
            getCurrentProductSpecifications(productId);

        System.debug('-----------------------------------');
        System.debug('Current Product Specifications');

        for (Product_Specification__c specification : currentSpecifications) {

            System.debug(
                specification.Specification__r.Name +
                ' : ' +
                specification.Specification_Value__c
            );
        }

        // Candidate Product Ids
        Set<Id> candidateProductIds = new Set<Id>();

        for (ProductCategoryProduct product : candidateProducts) {
            candidateProductIds.add(product.ProductId);
        }

        // Candidate Product Specifications
        List<Product_Specification__c> candidateSpecifications =
            getCandidateProductSpecifications(candidateProductIds);

        System.debug('-----------------------------------');
        System.debug('Candidate Product Specifications');

        for (Product_Specification__c specification : candidateSpecifications) {

            System.debug(
                specification.Product__r.Name +
                ' | ' +
                specification.Specification__r.Name +
                ' : ' +
                specification.Specification_Value__c
            );
        }
    }

    private static Id getCurrentProductCategory(Id productId) {

        ProductCategoryProduct categoryAssignment = [
            SELECT ProductCategoryId
            FROM ProductCategoryProduct
            WHERE ProductId = :productId
            LIMIT 1
        ];

        System.debug('Current Product Category Id: ' + categoryAssignment.ProductCategoryId);

        return categoryAssignment.ProductCategoryId;
    }

    private static List<ProductCategoryProduct> getCandidateProducts(
        Id categoryId,
        Id currentProductId
    ) {

        return [
            SELECT ProductId,
                   Product.Name,
                   Product.ProductCode
            FROM ProductCategoryProduct
            WHERE ProductCategoryId = :categoryId
            AND ProductId != :currentProductId
        ];
    }

    private static List<Product_Specification__c> getCurrentProductSpecifications(
        Id productId
    ) {

        return [
            SELECT Specification__r.Name,
                   Specification_Value__c
            FROM Product_Specification__c
            WHERE Product__c = :productId
        ];
    }

    private static List<Product_Specification__c> getCandidateProductSpecifications(
        Set<Id> candidateProductIds
    ) {

        return [
            SELECT Product__c,
                   Product__r.Name,
                   Specification__r.Name,
                   Specification_Value__c
            FROM Product_Specification__c
            WHERE Product__c IN :candidateProductIds
        ];
    }

}