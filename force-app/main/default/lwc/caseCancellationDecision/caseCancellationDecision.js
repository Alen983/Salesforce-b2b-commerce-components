import { LightningElement, api, wire } from 'lwc';
import { getRecord, updateRecord, getFieldValue } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { RefreshEvent } from 'lightning/refresh';

import DECISION_FIELD from '@salesforce/schema/Case.Cancellation_Decision__c';
import REJECTION_REASON_FIELD from '@salesforce/schema/Case.Rejection_Reason__c';
import ORDER_SUMMARY_FIELD from '@salesforce/schema/Case.Order_Summary__c';
import STATUS_FIELD from '@salesforce/schema/Case.Status';
import CASENUMBER_FIELD from '@salesforce/schema/Case.CaseNumber';

const FIELDS = [
    DECISION_FIELD,
    REJECTION_REASON_FIELD,
    ORDER_SUMMARY_FIELD,
    STATUS_FIELD,
    CASENUMBER_FIELD
];

export default class CaseCancellationDecision extends LightningElement {
    @api recordId;

    rejectionReason = '';
    showRejectForm = false;
    isSaving = false;
    loadError;

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredCase({ data, error }) {
        if (data) {
            this.loadError = undefined;
            this._case = data;
        } else if (error) {
            this.loadError = error;
            this._case = undefined;
        }
    }

    _case;

    get caseNumber() {
        return this._case ? getFieldValue(this._case, CASENUMBER_FIELD) : '';
    }

    get decision() {
        return this._case ? getFieldValue(this._case, DECISION_FIELD) : null;
    }

    get orderSummaryId() {
        return this._case ? getFieldValue(this._case, ORDER_SUMMARY_FIELD) : null;
    }

    get isCancellationRequest() {
        return !!this.orderSummaryId;
    }

    get alreadyDecided() {
        return !!this.decision;
    }

    get showActions() {
        return this.isCancellationRequest && !this.alreadyDecided && !this.loadError;
    }

    get statusMessage() {
        if (this.loadError) {
            return 'Could not load this case.';
        }
        if (!this.isCancellationRequest) {
            return 'This case is not an order cancellation request.';
        }
        if (this.alreadyDecided) {
            return `Decision already set: ${this.decision}.`;
        }
        return '';
    }

    handleApprove() {
        this.showRejectForm = false;
        this.saveDecision('Approved', null);
    }

    handleShowReject() {
        this.showRejectForm = true;
    }

    handleCancelReject() {
        this.showRejectForm = false;
        this.rejectionReason = '';
    }

    handleReasonChange(event) {
        this.rejectionReason = event.target.value;
    }

    handleConfirmReject() {
        const reason = (this.rejectionReason || '').trim();
        if (!reason) {
            this.toast('Rejection reason required', 'Please enter a reason for rejecting this request.', 'error');
            return;
        }
        this.saveDecision('Rejected', reason);
    }

    async saveDecision(decision, reason) {
        if (this.isSaving) {
            return;
        }
        this.isSaving = true;

        const fields = {
            Id: this.recordId,
            Cancellation_Decision__c: decision
        };
        if (decision === 'Rejected') {
            fields.Rejection_Reason__c = reason;
        }

        try {
            await updateRecord({ fields });
            this.toast(
                decision === 'Approved' ? 'Cancellation approved' : 'Cancellation rejected',
                `Case ${this.caseNumber || ''} has been updated.`.trim(),
                'success'
            );
            this.showRejectForm = false;
            this.rejectionReason = '';
            this.dispatchEvent(new RefreshEvent());
        } catch (e) {
            const message =
                e?.body?.output?.fieldErrors?.Rejection_Reason__c?.[0]?.message ||
                e?.body?.output?.errors?.[0]?.message ||
                e?.body?.message ||
                e?.message ||
                'Could not save the decision.';
            this.toast('Could not save', message, 'error');
        } finally {
            this.isSaving = false;
        }
    }

    toast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}