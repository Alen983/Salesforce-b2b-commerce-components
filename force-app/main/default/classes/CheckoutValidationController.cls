public with sharing class CheckoutValidationController {

@AuraEnabled
public static CheckoutAnalysisWrapper testCheckoutAnalysis(Id productId) {

    CartItemWrapper cartItem = new CartItemWrapper();

    cartItem.productId = productId;
    cartItem.requestedQuantity = 100;

    List<CartItemWrapper> cartItems =
        new List<CartItemWrapper>();

    cartItems.add(cartItem);

    return analyzeCartForCheckout(cartItems);
}// testing
    // ==========================================
    // Cart Item Wrapper
    // ==========================================
	

    public class CartItemWrapper {

    @AuraEnabled
    public Id productId { get; set; }

    @AuraEnabled
    public Id cartItemId { get; set; }

    @AuraEnabled
    public Integer requestedQuantity { get; set; }
}


    // ==========================================
    // Original Product Wrapper
    // ==========================================

    public class OriginalProductWrapper {

        @AuraEnabled
        public Id productId;

        @AuraEnabled
        public String productName;

        @AuraEnabled
        public String productCode;

        @AuraEnabled
        public Integer requestedQuantity;

        @AuraEnabled
        public Integer availableQuantity;

        @AuraEnabled
        public Integer updatedQuantity;

        @AuraEnabled
        public Decimal price;
    }


    // ==========================================
    // Alternative Product Wrapper
    // ==========================================

    public class AlternativeProductWrapper {

        @AuraEnabled
        public Id productId;

        @AuraEnabled
        public String productName;

        @AuraEnabled
        public String productCode;

        @AuraEnabled
        public Integer quantityToAdd;

        @AuraEnabled
        public Decimal similarity;

        @AuraEnabled
        public String reason;
    }


    // ==========================================
    // Specification Comparison Wrapper
    // ==========================================

    public class SpecificationComparisonWrapper {

        @AuraEnabled
        public String specificationName;

        @AuraEnabled
        public String originalValue;

        @AuraEnabled
        public String alternativeValue;
    }


    // ==========================================
    // Main Checkout Analysis Wrapper
    // ==========================================

    public class CheckoutAnalysisWrapper {

        @AuraEnabled
        public Boolean requiresInventoryResolution;

        @AuraEnabled
        public OriginalProductWrapper originalProduct;

        @AuraEnabled
        public AlternativeProductWrapper alternativeProduct;

        @AuraEnabled
        public List<SpecificationComparisonWrapper> specificationComparison;
    }


    // ==========================================
    // Main Checkout Analysis Method
    // ==========================================

    @AuraEnabled(cacheable=false)
    public static CheckoutAnalysisWrapper analyzeCartForCheckout(
        List<CartItemWrapper> cartItems
    ) {

        CheckoutAnalysisWrapper response =
            new CheckoutAnalysisWrapper();

        response.requiresInventoryResolution = false;

        if (cartItems == null || cartItems.isEmpty()) {
            return response;
        }

        for (CartItemWrapper cartItem : cartItems) {

            Map<String, Object> businessContext =
                BusinessContextBuilder.buildBusinessContext(
                    cartItem.productId,
                    cartItem.requestedQuantity
                );

            if (businessContext == null) {
                continue;
            }

            Map<String, Object> requestedProduct =
                (Map<String, Object>)
                    businessContext.get('requestedProduct');

            if (requestedProduct == null) {
                continue;
            }

            Integer shortageQuantity =
                Integer.valueOf(
                    String.valueOf(
                        requestedProduct.get('shortageQuantity')
                    )
                );

            if (shortageQuantity <= 0) {
                continue;
            }

            response.requiresInventoryResolution = true;

            buildOriginalProduct(
                response,
                requestedProduct
            );

            buildRecommendation(
                response,
                businessContext
            );

            buildSpecificationComparison(
                response,
                cartItem.productId
            );

            return response;
        }

        return response;
    }


    // ==========================================
    // Build Original Product
    // ==========================================

    private static void buildOriginalProduct(
        CheckoutAnalysisWrapper response,
        Map<String, Object> requestedProduct
    ) {

        OriginalProductWrapper product =
            new OriginalProductWrapper();

        product.productId =
            (Id) requestedProduct.get('productId');

        product.productName =
            String.valueOf(
                requestedProduct.get('productName')
            );

        product.productCode =
            String.valueOf(
                requestedProduct.get('productCode')
            );

        product.requestedQuantity =
            Integer.valueOf(
                String.valueOf(
                    requestedProduct.get('requestedQuantity')
                )
            );

        product.availableQuantity =
            Integer.valueOf(
                String.valueOf(
                    requestedProduct.get('availableQuantity')
                )
            );

        product.updatedQuantity =
            product.availableQuantity;

        if (requestedProduct.containsKey('price')) {

            product.price =
                Decimal.valueOf(
                    String.valueOf(
                        requestedProduct.get('price')
                    )
                );
        }

        response.originalProduct = product;
    }


    // ==========================================
    // Build AI Recommendation
    // ==========================================

    private static void buildRecommendation(
    CheckoutAnalysisWrapper response,
    Map<String, Object> businessContext
) {

    // Get shortage quantity from existing business context
    Map<String, Object> requestedProduct =
        (Map<String, Object>) businessContext.get('requestedProduct');

    if (requestedProduct == null) {
        return;
    }

    Integer shortageQuantity =
        Integer.valueOf(
            String.valueOf(
                requestedProduct.get('shortageQuantity')
            )
        );

    if (shortageQuantity <= 0) {
        return;
    }

    // Call existing Einstein AI service
    String aiResponse =
        EinsteinService.getRecommendations(
            businessContext
        );

    if (String.isBlank(aiResponse)) {
        return;
    }

    // Convert AI JSON into Apex objects
    Map<String, Object> aiResult =
        (Map<String, Object>) JSON.deserializeUntyped(
            aiResponse
        );

    if (!aiResult.containsKey('recommendations')) {
        return;
    }

    List<Object> recommendations =
        (List<Object>) aiResult.get('recommendations');

    if (recommendations == null || recommendations.isEmpty()) {
        return;
    }

    // We only want ONE recommendation
    Map<String, Object> recommendation =
        (Map<String, Object>) recommendations[0];

    String productCode =
        String.valueOf(
            recommendation.get('productCode')
        );

    if (String.isBlank(productCode)) {
        return;
    }

    // Find recommended product
    List<Product2> products = [
        SELECT Id,
               Name,
               ProductCode
        FROM Product2
        WHERE ProductCode = :productCode
        LIMIT 1
    ];

    if (products.isEmpty()) {
        return;
    }

    Product2 alternativeProduct =
        products[0];

    AlternativeProductWrapper alternative =
        new AlternativeProductWrapper();

    alternative.productId =
        alternativeProduct.Id;

    alternative.productName =
        alternativeProduct.Name;

    alternative.productCode =
        alternativeProduct.ProductCode;

    alternative.quantityToAdd =
        shortageQuantity;

    if (recommendation.containsKey('similarity') &&
        recommendation.get('similarity') != null) {

        alternative.similarity =
            Decimal.valueOf(
                String.valueOf(
                    recommendation.get('similarity')
                )
            );
    }

    if (recommendation.containsKey('reason') &&
        recommendation.get('reason') != null) {

        alternative.reason =
            String.valueOf(
                recommendation.get('reason')
            );
    }

    response.alternativeProduct =
        alternative;
}


    // ==========================================
    // Build Specification Comparison
    // ==========================================

    private static void buildSpecificationComparison(
    CheckoutAnalysisWrapper response,
    Id originalProductId
) {

    response.specificationComparison =
        new List<SpecificationComparisonWrapper>();

    if (originalProductId == null ||
        response.alternativeProduct == null ||
        response.alternativeProduct.productId == null) {

        return;
    }

    Id alternativeProductId =
        response.alternativeProduct.productId;

    Map<String, String> originalSpecifications =
        new Map<String, String>();

    Map<String, String> alternativeSpecifications =
        new Map<String, String>();

    // ==========================================
    // Original Product Specifications
    // ==========================================

    for (Product_Specification__c specification : [

        SELECT Specification__r.Name,
               Specification_Value__c
        FROM Product_Specification__c
        WHERE Product__c = :originalProductId

    ]) {

        originalSpecifications.put(
            specification.Specification__r.Name,
            specification.Specification_Value__c
        );
    }


    // ==========================================
    // Alternative Product Specifications
    // ==========================================

    for (Product_Specification__c specification : [

        SELECT Specification__r.Name,
               Specification_Value__c
        FROM Product_Specification__c
        WHERE Product__c = :alternativeProductId

    ]) {

        alternativeSpecifications.put(
            specification.Specification__r.Name,
            specification.Specification_Value__c
        );
    }


    // ==========================================
    // Combine Specification Names
    // ==========================================

    Set<String> specificationNames =
        new Set<String>();

    specificationNames.addAll(
        originalSpecifications.keySet()
    );

    specificationNames.addAll(
        alternativeSpecifications.keySet()
    );


    // ==========================================
    // Build Comparison
    // ==========================================

    for (String specificationName :
         specificationNames) {

        SpecificationComparisonWrapper comparison =
            new SpecificationComparisonWrapper();

        comparison.specificationName =
            specificationName;

        comparison.originalValue =
            originalSpecifications.containsKey(
                specificationName
            )
            ? originalSpecifications.get(
                specificationName
            )
            : 'Not Available';

        comparison.alternativeValue =
            alternativeSpecifications.containsKey(
                specificationName
            )
            ? alternativeSpecifications.get(
                specificationName
            )
            : 'Not Available';

        response.specificationComparison.add(
            comparison
        );
    }
}

}