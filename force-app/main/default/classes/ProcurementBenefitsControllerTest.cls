@IsTest
private class ProcurementBenefitsControllerTest {
    // OrderSummary totals are calculated fields, so a test record cannot set them directly.
    // JSON.deserialize lets us build an in-memory OrderSummary with those values.
    private static OrderSummary buildOrder(Decimal grandTotal, Decimal adjustment) {
        String json =
            '{"attributes":{"type":"OrderSummary"},"GrandTotalAmount":' +
            grandTotal +
            ',"TotalAdjDistAmount":' +
            adjustment +
            '}';
        return (OrderSummary) System.JSON.deserialize(json, OrderSummary.class);
    }

    @IsTest
    static void noOrdersMeansNoTier() {
        ProcurementBenefitsController.ordersOverride = new List<OrderSummary>();

        Test.startTest();
        ProcurementBenefitsController.ProcurementBenefitsWrapper result =
            ProcurementBenefitsController.getProcurementBenefits();
        Test.stopTest();

        System.assertEquals('No Tier Achieved', result.currentTier);
        System.assertEquals(0, result.totalSpend);
        System.assertEquals(0, result.highestOrderAmount);
        System.assertEquals(0, result.totalSavings);
    }

    @IsTest
    static void basicTierStartsAt2500() {
        ProcurementBenefitsController.ordersOverride = new List<OrderSummary>{
            buildOrder(1000, -50),
            buildOrder(1500, 0)
        };

        Test.startTest();
        ProcurementBenefitsController.ProcurementBenefitsWrapper result =
            ProcurementBenefitsController.getProcurementBenefits();
        Test.stopTest();

        System.assertEquals('Basic', result.currentTier);
        System.assertEquals(2500, result.totalSpend);
        System.assertEquals(1500, result.highestOrderAmount);
        System.assertEquals(50, result.totalSavings, 'Savings is the absolute value of the discount');
    }

    @IsTest
    static void premiumTierStartsAt5000() {
        ProcurementBenefitsController.ordersOverride = new List<OrderSummary>{
            buildOrder(5000, -100)
        };

        Test.startTest();
        ProcurementBenefitsController.ProcurementBenefitsWrapper result =
            ProcurementBenefitsController.getProcurementBenefits();
        Test.stopTest();

        System.assertEquals('Premium', result.currentTier);
        System.assertEquals(5000, result.totalSpend);
        System.assertEquals(100, result.totalSavings);
    }

    @IsTest
    static void eliteTierStartsAt10000() {
        ProcurementBenefitsController.ordersOverride = new List<OrderSummary>{
            buildOrder(4000, -200),
            buildOrder(7000, -300)
        };

        Test.startTest();
        ProcurementBenefitsController.ProcurementBenefitsWrapper result =
            ProcurementBenefitsController.getProcurementBenefits();
        Test.stopTest();

        System.assertEquals('Elite', result.currentTier);
        System.assertEquals(11000, result.totalSpend);
        System.assertEquals(7000, result.highestOrderAmount);
        System.assertEquals(500, result.totalSavings);
    }

    @IsTest
    static void justBelowBasicIsNoTier() {
        ProcurementBenefitsController.ordersOverride = new List<OrderSummary>{
            buildOrder(2499, 0)
        };

        Test.startTest();
        ProcurementBenefitsController.ProcurementBenefitsWrapper result =
            ProcurementBenefitsController.getProcurementBenefits();
        Test.stopTest();

        System.assertEquals('No Tier Achieved', result.currentTier);
    }

    @IsTest
    static void ordersWithNullAmountsAreIgnored() {
        // Missing totals must not break the sums
        ProcurementBenefitsController.ordersOverride = new List<OrderSummary>{
            (OrderSummary) System.JSON.deserialize(
                '{"attributes":{"type":"OrderSummary"}}',
                OrderSummary.class
            )
        };

        Test.startTest();
        ProcurementBenefitsController.ProcurementBenefitsWrapper result =
            ProcurementBenefitsController.getProcurementBenefits();
        Test.stopTest();

        System.assertEquals(0, result.totalSpend);
        System.assertEquals('No Tier Achieved', result.currentTier);
    }

    @IsTest
    static void realQueryPathRunsWithoutOverride() {
        // No override: exercises the real SOQL for a user with no buyer account
        Test.startTest();
        ProcurementBenefitsController.ProcurementBenefitsWrapper result =
            ProcurementBenefitsController.getProcurementBenefits();
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertNotEquals(null, result.currentTier);
    }
}