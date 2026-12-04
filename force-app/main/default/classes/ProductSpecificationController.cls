public with sharing class ProductSpecificationController {

    @AuraEnabled(cacheable=true)
    public static List<ProductSpecificationWrapper> getProductSpecifications(Id productId) {

        List<Product_Specification__c> productSpecifications = [
            SELECT Specification__r.Name,
                   Specification_Value__c
            FROM Product_Specification__c
            WHERE Product__c = :productId
            ORDER BY Specification__r.Name
        ];

        List<ProductSpecificationWrapper> specificationList = new List<ProductSpecificationWrapper>();

        for (Product_Specification__c ps : productSpecifications) {
            ProductSpecificationWrapper wrapper = new ProductSpecificationWrapper();
            wrapper.specificationName = ps.Specification__r.Name;
            wrapper.specificationValue = ps.Specification_Value__c;
            specificationList.add(wrapper);
        }

        return specificationList;
    }

    public class ProductSpecificationWrapper {
        @AuraEnabled
        public String specificationName;

        @AuraEnabled
        public String specificationValue;
    }
}