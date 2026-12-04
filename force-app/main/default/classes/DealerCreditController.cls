public with sharing class DealerCreditController {

    // Test seam: always null in production, only tests set it.
    // Lets a test pretend the logged-in user has a Contact that belongs to this Account
    // (a real Experience Cloud buyer user cannot be created cheaply in a unit test).
    @TestVisible
    private static Id contactAccountIdOverride;

    @AuraEnabled(cacheable=true)
    public static Account getDealerCredit() {

        Id accountId = findDealerAccountId();

        System.debug('ACCOUNT ID = ' + accountId);

        if (accountId == null) {
            System.debug('NO DEALER ACCOUNT FOUND FOR CURRENT USER');
            return null;
        }

        Account dealerAccount = [
            SELECT Id,
                   Name,
                   Purchase_Order_Credit_Limit__c,
                   Purchase_Order_Used_Credit__c,
                   Purchase_Order_Available_Credit__c
            FROM Account
            WHERE Id = :accountId
            LIMIT 1
        ];

        System.debug('DEALER ACCOUNT = ' + dealerAccount);
        System.debug('CREDIT LIMIT = ' + dealerAccount.Purchase_Order_Credit_Limit__c);
        System.debug('USED CREDIT = ' + dealerAccount.Purchase_Order_Used_Credit__c);
        System.debug('AVAILABLE CREDIT = ' + dealerAccount.Purchase_Order_Available_Credit__c);

        return dealerAccount;
    }

    // Finds the dealer Account for the logged-in user.
    //   1. Preferred: the Account of the Contact that is linked to the user.
    //      This does not depend on any email address, so it keeps working when the
    //      Contact's email is blank or different from the user's email.
    //   2. Fallback (the original behaviour): match the user's email to a Contact email.
    //      Kept so users without a linked Contact (for example internal users) behave as before.
    @TestVisible
    private static Id findDealerAccountId() {
        Id accountId = contactAccountIdOverride != null
            ? contactAccountIdOverride
            : findAccountIdFromUserContact();

        if (accountId != null) {
            return accountId;
        }

        return findAccountIdFromContactEmail();
    }

    private static Id findAccountIdFromUserContact() {
        List<User> users = [
            SELECT Contact.AccountId
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];

        if (users.isEmpty() || users[0].Contact == null) {
            return null;
        }

        return users[0].Contact.AccountId;
    }

    private static Id findAccountIdFromContactEmail() {
        String userEmail = UserInfo.getUserEmail();

        System.debug('CURRENT USER EMAIL = ' + userEmail);

        List<Contact> contacts = [
            SELECT Id, Email, AccountId, Account.Name
            FROM Contact
            WHERE Email = :userEmail
            AND AccountId != null
            LIMIT 1
        ];

        System.debug('CONTACTS FOUND = ' + contacts);

        if (contacts.isEmpty()) {
            System.debug('NO CONTACT FOUND FOR EMAIL');
            return null;
        }

        return contacts[0].AccountId;
    }
}