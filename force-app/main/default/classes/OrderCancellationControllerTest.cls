@IsTest
private class OrderCancellationControllerTest {
    @IsTest
    static void getEligibilityReturnsMessageWhenOrderSummaryMissing() {
        Test.startTest();
        OrderCancellationController.EligibilityResult result =
            OrderCancellationController.getEligibility(null);
        Test.stopTest();

        System.assertEquals(false, result.canRequest);
        System.assertEquals('Order information is missing.', result.message);
    }

    @IsTest
    static void getEligibilityReturnsMessageWhenOrderSummaryNotFound() {
        Id fakeOrderSummaryId = buildFakeOrderSummaryId();

        Test.startTest();
        OrderCancellationController.EligibilityResult result =
            OrderCancellationController.getEligibility(fakeOrderSummaryId);
        Test.stopTest();

        System.assertEquals(false, result.canRequest);
        System.assertEquals(
            'We could not find this order for your account.',
            result.message
        );
    }

    @IsTest
    static void submitRequestValidatesAcknowledgment() {
        Id fakeOrderSummaryId = buildFakeOrderSummaryId();

        Test.startTest();
        OrderCancellationController.SubmitResult result =
            OrderCancellationController.submitRequest(
                fakeOrderSummaryId,
                'Duplicate order',
                'Please cancel this order.',
                false
            );
        Test.stopTest();

        System.assertEquals(false, result.success);
        System.assertEquals(
            'Please confirm you understand the cancellation policy.',
            result.message
        );
    }

    @IsTest
    static void submitRequestValidatesReason() {
        Id fakeOrderSummaryId = buildFakeOrderSummaryId();

        Test.startTest();
        OrderCancellationController.SubmitResult result =
            OrderCancellationController.submitRequest(
                fakeOrderSummaryId,
                'Invalid reason',
                'Please cancel this order.',
                true
            );
        Test.stopTest();

        System.assertEquals(false, result.success);
        System.assertEquals('Please select a valid cancellation reason.', result.message);
    }

    @IsTest
    static void submitRequestReturnsNotFoundForUnknownOrder() {
        Id fakeOrderSummaryId = buildFakeOrderSummaryId();

        Test.startTest();
        OrderCancellationController.SubmitResult result =
            OrderCancellationController.submitRequest(
                fakeOrderSummaryId,
                'Pricing issue',
                'Need to cancel due to pricing.',
                true
            );
        Test.stopTest();

        System.assertEquals(false, result.success);
        System.assertEquals(
            'We could not find this order for your account.',
            result.message
        );
    }

    // ---- Tests that use the pretend OrderSummary (orderSummaryOverride) ----

    // Standard User has no field-level security on the new Case fields, so the
    // Case insert works the same whether or not the deploy user later gets the permission set.
    private static User buildStandardUser() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        String uniq = String.valueOf(Math.abs(Crypto.getRandomInteger()));
        return new User(
            Alias = 'cxl' + uniq.left(4),
            Email = 'cxl' + uniq + '@example.com',
            Username = 'cxl' + uniq + '@example.com.test',
            LastName = 'Canceller',
            ProfileId = p.Id,
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles'
        );
    }

    private static OrderSummary buildOrderSummary(String orderNumber, String status) {
        return new OrderSummary(
            Id = buildFakeOrderSummaryId(),
            OrderNumber = orderNumber,
            Status = status
        );
    }

    private static Case buildOpenCase() {
        // CaseNumber is read-only, so deserialize to set it on an in-memory Case
        return (Case) System.JSON.deserialize(
            '{"attributes":{"type":"Case"},"Id":"500000000000001AAA","CaseNumber":"00001234"}',
            Case.class
        );
    }

    @IsTest
    static void getEligibilityAllowsRequestForEligibleOrder() {
        OrderCancellationController.orderSummaryOverride = buildOrderSummary('ORD-1', 'Created');
        OrderCancellationController.useOpenCaseOverride = true;
        OrderCancellationController.openCaseOverride = null;

        Test.startTest();
        OrderCancellationController.EligibilityResult result =
            OrderCancellationController.getEligibility(buildFakeOrderSummaryId());
        Test.stopTest();

        System.assertEquals(true, result.canRequest);
        System.assertEquals(false, result.hasOpenRequest);
        System.assertEquals('ORD-1', result.orderNumber);
        System.assertEquals('Created', result.orderStatus);
    }

    @IsTest
    static void getEligibilityReportsExistingOpenRequest() {
        OrderCancellationController.orderSummaryOverride = buildOrderSummary('ORD-2', 'Created');
        OrderCancellationController.useOpenCaseOverride = true;
        OrderCancellationController.openCaseOverride = buildOpenCase();

        Test.startTest();
        OrderCancellationController.EligibilityResult result =
            OrderCancellationController.getEligibility(buildFakeOrderSummaryId());
        Test.stopTest();

        System.assertEquals(false, result.canRequest);
        System.assertEquals(true, result.hasOpenRequest);
        System.assertEquals('00001234', result.caseNumber);
        System.assertEquals('A cancellation request is already under review.', result.message);
    }

    @IsTest
    static void getEligibilityBlocksIneligibleStatus() {
        OrderCancellationController.orderSummaryOverride = buildOrderSummary('ORD-3', 'Fulfilled');
        OrderCancellationController.useOpenCaseOverride = true;
        OrderCancellationController.openCaseOverride = null;

        Test.startTest();
        OrderCancellationController.EligibilityResult result =
            OrderCancellationController.getEligibility(buildFakeOrderSummaryId());
        Test.stopTest();

        System.assertEquals(false, result.canRequest);
        System.assertEquals(
            'Cancellation requests are only available while the order is being processed.',
            result.message
        );
    }

    @IsTest
    static void submitRequestBlocksWhenOpenRequestExists() {
        OrderCancellationController.orderSummaryOverride = buildOrderSummary('ORD-4', 'Created');
        OrderCancellationController.useOpenCaseOverride = true;
        OrderCancellationController.openCaseOverride = buildOpenCase();

        Test.startTest();
        OrderCancellationController.SubmitResult result =
            OrderCancellationController.submitRequest(
                buildFakeOrderSummaryId(),
                'Other',
                null,
                true
            );
        Test.stopTest();

        System.assertEquals(false, result.success);
        System.assertEquals(
            'A cancellation request is already under review for this order.',
            result.message
        );
    }

    @IsTest
    static void submitRequestBlocksIneligibleStatus() {
        OrderCancellationController.orderSummaryOverride = buildOrderSummary('ORD-5', 'Fulfilled');
        OrderCancellationController.useOpenCaseOverride = true;
        OrderCancellationController.openCaseOverride = null;

        Test.startTest();
        OrderCancellationController.SubmitResult result =
            OrderCancellationController.submitRequest(
                buildFakeOrderSummaryId(),
                'Other',
                null,
                true
            );
        Test.stopTest();

        System.assertEquals(false, result.success);
        System.assertEquals(
            'This order is no longer eligible for a cancellation request.',
            result.message
        );
    }

    @IsTest
    static void submitRequestCreatesCaseForEligibleOrder() {
        User buyer = buildStandardUser();
        insert buyer;

        System.runAs(buyer) {
            OrderCancellationController.orderSummaryOverride = buildOrderSummary('ORD-6', 'Created');
            OrderCancellationController.useOpenCaseOverride = true;
            OrderCancellationController.openCaseOverride = null;
            OrderCancellationController.orderItemsOverride = buildOrderItems(
                new List<String>{ 'Samsung 23L Grill Microwave Oven', 'Shipping Charge Product' },
                new List<Decimal>{ 47, 1 }
            );

            Test.startTest();
            OrderCancellationController.SubmitResult result =
                OrderCancellationController.submitRequest(
                    buildFakeOrderSummaryId(),
                    'Pricing issue',
                    '  Please cancel.  ',
                    true
                );
            Test.stopTest();

            System.assertEquals(true, result.success, result.message);
            System.assertNotEquals(null, result.caseId);
            System.assertNotEquals(null, result.caseNumber);

            Case created = [
                SELECT Subject, Description, Origin, Status
                FROM Case
                WHERE Id = :result.caseId
            ];
            System.assert(created.Subject.contains('ORD-6'));
            System.assert(created.Description.contains('Reason: Pricing issue'));
            System.assert(created.Description.contains('Comments: Please cancel.'));
            System.assert(
                created.Description.contains('Samsung 23L Grill Microwave Oven (Qty: 47)'),
                'Description should list ordered products for the admin'
            );
            System.assert(
                created.Description.contains('Shipping Charge Product (Qty: 1)'),
                'Description should list all order lines'
            );
            System.assertEquals('Web', created.Origin);
            System.assertEquals('New', created.Status);
        }
    }

    @IsTest
    static void submitRequestReturnsFriendlyMessageWhenInsertFails() {
        // An order number this long makes the Case Subject exceed 255 characters,
        // so the insert fails and the controller must return a message instead of throwing.
        User buyer = buildStandardUser();
        insert buyer;

        System.runAs(buyer) {
            OrderCancellationController.orderSummaryOverride = buildOrderSummary(
                'X'.repeat(300),
                'Created'
            );
            OrderCancellationController.useOpenCaseOverride = true;
            OrderCancellationController.openCaseOverride = null;

            Test.startTest();
            OrderCancellationController.SubmitResult result =
                OrderCancellationController.submitRequest(
                    buildFakeOrderSummaryId(),
                    'Other',
                    null,
                    true
                );
            Test.stopTest();

            System.assertEquals(false, result.success);
            System.assert(result.message.startsWith('We could not submit your request'));
        }
    }

    private static Id buildFakeOrderSummaryId() {
        String prefix = '1Os';
        String suffix = '000000000000';

        if (Schema.OrderSummary.SObjectType.getDescribe().getKeyPrefix() != null) {
            prefix = Schema.OrderSummary.SObjectType.getDescribe().getKeyPrefix();
        }

        return (Id) JSON.deserialize(
            '"' + prefix + suffix + '"',
            Id.class
        );
    }

    private static List<OrderItem> buildOrderItems(
        List<String> productNames,
        List<Decimal> quantities
    ) {
        List<OrderItem> items = new List<OrderItem>();
        for (Integer i = 0; i < productNames.size(); i++) {
            OrderItem item = new OrderItem(Quantity = quantities[i]);
            item.putSObject('Product2', new Product2(Name = productNames[i]));
            items.add(item);
        }
        return items;
    }
}