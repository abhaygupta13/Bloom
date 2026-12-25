import { LightningElement, api, track, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import LEASING_RECEIPT_OBJECT from '@salesforce/schema/LeasingReceiptAcknowledgment__c';
import PAYMENT_TYPE_FIELD from '@salesforce/schema/LeasingReceiptAcknowledgment__c.PaymentType__c';
import BEING_TOWARDS_FIELD from '@salesforce/schema/LeasingReceiptAcknowledgment__c.BeingTowards__c';
import BANK_NAME_FIELD from '@salesforce/schema/LeasingReceiptAcknowledgment__c.BankName__c';
import COLLECTION_METHOD_FIELD from '@salesforce/schema/LeasingReceiptAcknowledgment__c.CollectionMethod__c';
import loadData from '@salesforce/apex/LeasingReceiptController.loadData';
import saveReceipt from '@salesforce/apex/LeasingReceiptController.saveReceipt';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getRecord } from 'lightning/uiRecordApi';

const FIELDS = [
    'BankAccount__c.Name',
    'BankAccount__c.AccountNumberCorporate__c'
];

export default class LeasingReceipt extends LightningElement {

    @api recordId;
    projectName;
    unitName;
    paymentType;
    paymentTypeOptions = [];
    recordTypeId;
    beingTowardsOptions = [];
    rawBeingTowardsOptions = [];
    beingTowardsValues = [];
    collectionMethod;
    orderCollectionMethod = 'Collected under Bloom Name';
    collectionMethodOptions = [
        { label: 'Collected under Bloom Name', value: 'Collected under Bloom Name' },
        { label: 'Submitted to Landlord', value: 'Submitted to Landlord' }
    ];
    isThirdParty = false;
    isIntercompany = false;
    isBankChargesApplicable = false;
    isSaveDisabled = false;
    allowPdcAsAdvance = false;
    receivingEntity;
    bankCharges;
    accountName;
    bankName;
    bankNameOptions = [];
    note;

    @track rows = [];
    allRows = [];

    projectId;
    bankAccount;
    sapContract;
    bankAccountName;
    bankAccountNumber;
    leasingStartDate;

    get isReferenceDisabled() {
        return !this.paymentType || this.paymentType.toLowerCase() === 'cheque';
    }

    get isChequeDisabled() {
        return !this.paymentType || this.paymentType.toLowerCase() !== 'cheque';
    }

    @wire(getRecord, { recordId: '$bankAccount', fields: FIELDS })
    wiredBank({ data }) {
        if (data) {
            const name = data.fields.Name.value;
            const accNo = data.fields.AccountNumberCorporate__c.value;

            this.bankAccountName = accNo
                ? `${name} - ${accNo}`
                : name;
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: BANK_NAME_FIELD
    })
    wiredBankNames({ data, error }) {
        if (data) {
            this.bankNameOptions = data.values;
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: COLLECTION_METHOD_FIELD
    })
    wiredCollectionMethods({ data, error }) {
        if (data) {
            this.collectionMethodOptions = data.values;
        }
    }

    matchingInfo = {
        primaryField: { fieldPath: 'Name' },
        additionalFields: [{ fieldPath: 'AccountNumberCorporate__c' }]
    };

    displayInfo = {
        primaryField: 'Name',
        additionalFields: ['AccountNumberCorporate__c']
    };

    isAdvance = false;
    amount;
    chequeDate;
    verifyDate;
    receiptDate;
    chequeNumber;
    referenceNumber;
    // sapDocumentNumber;

    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference) {
            this.recordId = currentPageReference.state.recordId;
        }
    }

    handleBankName(event) {
        this.bankName = event.detail.value;
    }

    handleNote(event) {
        this.note = event.target.value;
    }

    handleIntercompany(event) {
        this.isIntercompany = event.target.checked;
        if (!this.isIntercompany) {
            this.receivingEntity = null;
        }
    }

    handleReceivingEntity(event) {
        this.receivingEntity = event.target.value;
    }

    handleBankChargesApplicable(event) {
        this.isBankChargesApplicable = event.target.checked;
        if (!this.isBankChargesApplicable) {
            this.bankCharges = null;
        }
    }

    handleBankCharges(event) {
        this.bankCharges = event.target.value;
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: BEING_TOWARDS_FIELD
    })
    wiredBeingTowards({ data, error }) {

        if (data) {
            this.rawBeingTowardsOptions = data.values;
            this.buildBeingTowardsOptions();
        }
    }

    @wire(getObjectInfo, { objectApiName: LEASING_RECEIPT_OBJECT })
    objectInfo({ data, error }) {
        if (data) {
            this.recordTypeId = data.defaultRecordTypeId;
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: PAYMENT_TYPE_FIELD
    })
    wiredPaymentTypes({ data, error }) {

        if (data) {
            this.paymentTypeOptions = data.values;
        }
    }

    get isCollectionMethodDisabled() {
        return this.orderCollectionMethod === 'Collected under Bloom Name';
    }

    handleCollectionMethod(event) {
        if (!this.isThirdParty || this.isCollectionMethodDisabled) {
            this.collectionMethod = this.isThirdParty ? 'Collected under Bloom Name' : null;
            return;
        }
        this.collectionMethod = event.detail.value;
        this.checkCollectionMethod();
    }

    handleBeingTowards(event) {
        this.beingTowardsValues = event.detail.value;
        // Preserve existing Collection Method logic.
  this.checkCollectionMethod();
  // Third Party + Collected under Bloom Name:
  // allow only one Being Towards value.
  if (
    this.isThirdParty &&
    this.collectionMethod === 'Collected under Bloom Name' &&
    this.beingTowardsValues.length > 1
  ) {
    const bloomCollectionFee = this.beingTowardsValues.find(
      val =>
        val &&
        (
          val.toLowerCase().includes('admin') ||
          val.toLowerCase().includes('security')
        )
    );
    this.beingTowardsValues = [
      bloomCollectionFee || this.beingTowardsValues[0]
    ];
    this.dispatchEvent(
      new ShowToastEvent({
        title: 'Notice',
        message: 'Only one Being Towards value can be selected when Collection Method is Collected under Bloom Name.',
        variant: 'warning'
      })
    );
  }
        this.filterRows();

        }
  checkCollectionMethod() {
    if (!this.isThirdParty) {
      this.collectionMethod = null;
      return;
    }
    if (this.orderCollectionMethod === 'Collected under Bloom Name') {
      this.collectionMethod = 'Collected under Bloom Name';
      return;
    }
    const hasBloomCollectionFee = this.beingTowardsValues && this.beingTowardsValues.some(val =>
      val && (val.toLowerCase().includes('admin') || val.toLowerCase().includes('security'))
    );
    if (hasBloomCollectionFee) {
      this.collectionMethod = 'Collected under Bloom Name';
    } else {
      this.collectionMethod = this.orderCollectionMethod || 'Submitted to Landlord';
    }
    }

    checkIfAdvanceDate() {
        if (this.leasingStartDate) {
            const leasingStart = new Date(this.leasingStartDate);
            leasingStart.setHours(0, 0, 0, 0);

            if (this.chequeDate) {
                const cDate = new Date(this.chequeDate);
                cDate.setHours(0, 0, 0, 0);
                if (cDate < leasingStart) {
                    this.isAdvance = true;
                    return true;
                }
            }
            if (this.verifyDate) {
                const pDate = new Date(this.verifyDate);
                pDate.setHours(0, 0, 0, 0);
                if (pDate < leasingStart) {
                    this.isAdvance = true;
                    return true;
                }
            }
        }
        return false;
    }

    handleChequeDate(event) {
        this.chequeDate = event.target.value;
        this.checkIfAdvanceDate();
        
        // Clear custom validity when user changes the date
        const chequeDateField = this.template.querySelector('.date-field');
        if (chequeDateField) {
            chequeDateField.setCustomValidity('');
            chequeDateField.reportValidity();
        }
    }

    handleVerifyDate(event) {
        this.verifyDate = event.target.value;
        this.receiptDate = this.verifyDate;
        this.checkIfAdvanceDate();
        
        // Clear custom validity when user changes the date
        const dateFields = this.template.querySelectorAll('.date-field');
        if (dateFields && dateFields.length > 1) {
            dateFields[1].setCustomValidity('');
            dateFields[1].reportValidity();
        }
    }

    // handleReceiptDate(event){
    //     this.receiptDate = event.target.value;
    // }

    handleChequeNumber(event) {
        this.chequeNumber = event.target.value;
    }

    handleReferenceNumber(event) {
        this.referenceNumber = event.target.value;
    }

    // handleSAPDocumentNumber(event){
    //     this.sapDocumentNumber = event.target.value;
    // }

    connectedCallback() {

        console.log('Leasing Order Record Id:', this.recordId);

        loadData({ leasingOrderId: this.recordId })
            .then(result => {
                console.log('Apex Result:', result);

                this.bankAccountName = result.bankAccountName && result.bankAccountNumber
                    ? `${result.bankAccountName} - ${result.bankAccountNumber}`
                    : result.bankAccountName;

                this.projectId = result.projectId;
                this.projectName = result.projectName;
                this.unitName = result.unitName;
                this.bankAccount = result.bankAccount;
                this.accountName = result.accountName;
                this.bankAccountName = result.bankAccountName && result.bankAccountNumber
                    ? `${result.bankAccountName} - ${result.bankAccountNumber}`
                    : result.bankAccountName;
                this.bankAccountNumber = result.bankAccountNumber;
                this.sapContract = result.sapContract;
                this.leasingStartDate = result.leasingStartDate;
                this.allowPdcAsAdvance = result.allowPdcAsAdvance === true;
                this.isThirdParty = result.isThirdParty === true;
                if (!this.isThirdParty) {
                    this.orderCollectionMethod = null;
                    this.collectionMethod = null;
                } else {
                    this.orderCollectionMethod = result.collectionMethod || 'Submitted to Landlord';
                    this.collectionMethod = this.orderCollectionMethod;
                }

                this.allRows = result?.rows;
                this.buildBeingTowardsOptions();
                this.filterRows();
                this.checkIfAdvanceDate();

                if (!this.rows || this.rows.length === 0) {
                    this.isAdvance = true;
                }
                if (this.isThirdParty) {
                    this.isAdvance = false;
                }

                console.log('Rows:', this.rows);
            })
            .catch(error => {
                console.error(error);
            })
    }

    handleAdvance(event) {
        this.isAdvance = event.target.checked;
    }

    handlePaymentType(event) {
        this.paymentType = event.detail.value;
        
        if (this.paymentType.toLowerCase() === 'cheque') {
            this.referenceNumber = null;
        } else {
            this.chequeNumber = null;
        }

        this.template.querySelectorAll('.conditional-field').forEach(field => {
            field.setCustomValidity('');
            field.reportValidity();
        });
    }

    handleAmount(event) {
        this.amount = event.target.value;
    }

    handleApply(event){
        const index = event.target.dataset.index;
        const checked = event.target.checked;

        let updatedRows = JSON.parse(JSON.stringify(this.rows));

        updatedRows[index].apply = checked;

        if (checked) {
            updatedRows[index].appliedAmount = updatedRows[index].totalAmount;
        } else {
            updatedRows[index].appliedAmount = null;
        }

        this.rows = updatedRows;
    }

    handleAppliedAmount(event) {
        const index = event.target.dataset.index;
        const value = event.target.value;

        let updatedRows = JSON.parse(JSON.stringify(this.rows));

        const appliedAmount = value ? Number(value) : null;
        const totalAmount = Number(updatedRows[index].totalAmount);

        updatedRows[index] = {
            ...updatedRows[index],
            appliedAmount: appliedAmount,
            apply: appliedAmount !== null && appliedAmount === totalAmount
        };

        this.rows = updatedRows;

    }

    handleBankAccount(event) {
        this.bankAccount = event.detail.recordId;
        this.bankAccountName = event.detail.label;
    }

    handleCancel() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    handleSave() {
        this.checkIfAdvanceDate();

        if (this.verifyDate && this.leasingStartDate) {

            const postingDate = new Date(this.verifyDate);
            const leasingStart = new Date(this.leasingStartDate);
            console.log('274');
            if (postingDate < leasingStart && !this.isAdvance) {
                console.log('true');

                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Warning!',
                        message: 'Posting Date cannot be before Leasing Order Start Date',
                        variant: 'warning',
                        mode: 'dismissable'
                    }))
            }

            // Prevent multiple clicks
            if (this.isSaveDisabled) {
                return;
            }

            this.isSaveDisabled = true;

            const allValid = [...this.template.querySelectorAll('.req-field')]
                .reduce((validSoFar, field) => {
                    field.reportValidity();
                    return validSoFar && field.checkValidity();
                }, true);

            if (!allValid) {
                this.isSaveDisabled = false;
                return;
            }

            // Validate date fields for advance payment
            let isDateValid = true;
            const dateFields = this.template.querySelectorAll('.date-field');
            const today = new Date();
            today.setHours(0, 0, 0, 0);

            if (this.isAdvance) {
                // Validate Posting Date
                if (this.verifyDate) {
                    const postingDate = new Date(this.verifyDate);
                    postingDate.setHours(0, 0, 0, 0);

                    if (postingDate > today && !this.allowPdcAsAdvance) {
                        isDateValid = false;
                        dateFields[1].setCustomValidity('Posting Date cannot be in future for advance payment');
                    } else {
                        dateFields[1].setCustomValidity('');
                    }
                }

                // Validate Maturity/Value/Cheque Date
                if (this.chequeDate) {
                    const chequeDate = new Date(this.chequeDate);
                    chequeDate.setHours(0, 0, 0, 0);

                    if (chequeDate > today && !this.allowPdcAsAdvance) {
                        isDateValid = false;
                        dateFields[0].setCustomValidity('Maturity/Value/Cheque Date cannot be in future for advance payment');
                    } else {
                        dateFields[0].setCustomValidity('');
                    }

                    
                }
            } else {
                // Clear custom validity when not advance payment
                dateFields[0].setCustomValidity('');
                dateFields[1].setCustomValidity('');
            }

            // Restrict allocation to future due dates when cheque date is today (Only if NOT advance payment)
            if (this.chequeDate && !this.isAdvance) {
                const chequeDate = new Date(this.chequeDate);
                chequeDate.setHours(0, 0, 0, 0);

                if (chequeDate.getTime() === today.getTime()) {

                    const hasFutureDueDate = this.rows.some(row => {
                        if (!row.appliedAmount || row.appliedAmount <= 0) {
                            return false;
                        }

                        const dueDate = new Date(row.dueDate);
                        dueDate.setHours(0, 0, 0, 0);

                        return dueDate > today;
                    });

                    if (hasFutureDueDate) {
                        this.isSaveDisabled = false;

                        this.dispatchEvent(
                            new ShowToastEvent({
                                title: 'Error',
                                message: 'Future invoices cannot be allocated when Maturity/Value/Cheque Date is today.',
                                variant: 'error'
                            })
                        );

                        return;
                    }
                }
            }

                

            // Report validity for date fields
            dateFields.forEach(field => field.reportValidity());

            if (!isDateValid) {
                this.isSaveDisabled = false;
                return;
            }

            let isConditionalValid = true;

            const paymentType = this.paymentType ? this.paymentType.toLowerCase() : '';

            if (paymentType === 'cheque') {
                if (!this.chequeNumber) {
                    isConditionalValid = false;
                    this.template.querySelectorAll('.conditional-field')[1]
                        .setCustomValidity('Cheque Number is required for Cheque payment');
                } else {
                    this.template.querySelectorAll('.conditional-field')[1]
                        .setCustomValidity('');
                }

                this.template.querySelectorAll('.conditional-field')[0]
                    .setCustomValidity('');

            } else {
                if (!this.referenceNumber) {
                    isConditionalValid = false;
                    this.template.querySelectorAll('.conditional-field')[0]
                        .setCustomValidity('Reference Number is required');
                } else {
                    this.template.querySelectorAll('.conditional-field')[0]
                        .setCustomValidity('');
                }

                this.template.querySelectorAll('.conditional-field')[1]
                    .setCustomValidity('');
            }

            this.template.querySelectorAll('.conditional-field')
                .forEach(field => field.reportValidity());

            if (!isConditionalValid) {
                this.isSaveDisabled = false;
                return;
            }

            let receipt = {
                LeasingOrder__c: this.recordId,
                Amount__c: this.amount,
                PaymentType__c: this.paymentType,
                BankName__c: this.bankName,
                BeingTowards__c: this.beingTowardsValues.join(';'),
                ChequeDate__c: this.chequeDate,
                VerifyDate__c: this.verifyDate,
                ReceiptDate__c: this.receiptDate,
                ChequeNumber__c: this.chequeNumber,
                ReferenceNumber__c: this.referenceNumber,
                BankAccount__c: this.bankAccount,
                IsIntercompanyTransaction__c: this.isIntercompany,
                ReceivingEntity__c: this.receivingEntity,
                BankChargesApplicable__c: this.isBankChargesApplicable,
                IsAdvancePayment__c: this.isThirdParty ? false : this.isAdvance,
                BankCharges__c: this.bankCharges,
                Note__c : this.note,
                CollectionMethod__c: this.isThirdParty ? this.collectionMethod : null
            };
            // Validate that if isAdvance is true, at least one row should have appliedAmount
            if (!this.isAdvance) {
                const hasAppliedAmount = this.rows.some(row => row.appliedAmount && row.appliedAmount > 0);
                if (!hasAppliedAmount) {
                    this.isSaveDisabled = false;
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Error',
                            message: 'Atleast one onvoice should have allocation',
                            variant: 'error'
                        })
                    );
                    return;
                }
            }

            let totalAmount = 0;
            for (let row of this.rows) {
                if (row.appliedAmount == 0) {
                    this.isSaveDisabled = false;
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Error',
                            message: 'Applied amount is invalid. It should be blank or contains non-zero value',
                            variant: 'error'
                        }))
                    return;
                }
                if (row?.appliedAmount)
                    totalAmount += row.appliedAmount;
            }
            if (totalAmount > this.amount) {
                this.isSaveDisabled = false;
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: 'Total applied amount is invalid. It should be less than or equals to Receipt amount',
                    variant: 'error'
                }))
                return;
            }

            saveReceipt({
                leasingOrderId: this.recordId,
                receipt: receipt,
                rowsJson: JSON.stringify(this.rows)
            })
                .then(() => {
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Success',
                            message: 'Receipt created successfully',
                            variant: 'success'
                        })
                    );

                    setTimeout(() => {
                        this.dispatchEvent(new CloseActionScreenEvent());
                        eval("$A.get('e.force:refreshView').fire();");
                    }, 800);
                })
                .catch(error => {

                    // Re-enable on error
                    this.isSaveDisabled = false;

                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Error',
                            message: error.body?.message || 'Error creating receipt',
                            variant: 'error'
                        })
                    );
                });
        }
    }

    buildBeingTowardsOptions() {
        if (!this.allRows || !this.rawBeingTowardsOptions || this.rawBeingTowardsOptions.length === 0) {
            return;
        }

        const validPicklistMap = new Map();
        this.rawBeingTowardsOptions.forEach(opt => {
            validPicklistMap.set(opt.value.toLowerCase(), opt);
        });

        const dynamicOptions = [];
        const addedValues = new Set();

        // 1. Only include 'Rent Installment' if active payment schedules exist on this order
        const hasSchedules = this.allRows.some(row => row.type === 'schedule');
        if (hasSchedules) {
            const rentOpt = validPicklistMap.get('rent installment');
            const rentVal = rentOpt ? rentOpt.value : 'Rent Installment';
            const rentLabel = rentOpt ? rentOpt.label : 'Rent Installment';
            dynamicOptions.push({ label: rentLabel, value: rentVal });
            addedValues.add(rentVal.toLowerCase());
        }

        // 2. Only include Other Charges that actually exist on this Leasing Order
        this.allRows.forEach(row => {
            if (row.type === 'charge' && row.subType) {
                const subTypeLower = row.subType.toLowerCase();
                if (!addedValues.has(subTypeLower)) {
                    if (validPicklistMap.has(subTypeLower)) {
                        const matchedOpt = validPicklistMap.get(subTypeLower);
                        dynamicOptions.push({ label: matchedOpt.label, value: matchedOpt.value });
                        addedValues.add(matchedOpt.value.toLowerCase());
                    } else {
                        dynamicOptions.push({ label: row.subType, value: row.subType });
                        addedValues.add(subTypeLower);
                    }
                }
            }
        });

        // 3. Fallback: if no schedules or charges exist on the order, default to Rent Installment
        if (dynamicOptions.length === 0) {
            const rentOpt = validPicklistMap.get('rent installment');
            const rentVal = rentOpt ? rentOpt.value : 'Rent Installment';
            const rentLabel = rentOpt ? rentOpt.label : 'Rent Installment';
            dynamicOptions.push({ label: rentLabel, value: rentVal });
        }

        this.beingTowardsOptions = dynamicOptions;
    }

        filterRows() {
            try {
                console.log(this.beingTowardsValues)
                if (!this.allRows) return;
                this.rows = []
                if (this.beingTowardsValues?.length > 0) {
                    if (this.beingTowardsValues.includes('Rent Installment')) {
                        this.rows = this.allRows.filter(row => row?.type == 'schedule');
                    }

                    this.rows = [
                        ...this.rows,
                        ...this.allRows.filter(row =>
                            row?.type == 'charge' && this.beingTowardsValues.includes(row?.subType)
                        )
                    ];
                }
                if (!this.rows || this.rows.length === 0) {
                    this.isAdvance = true;
                } else {
                    this.checkIfAdvanceDate();
                }
            } catch (e) {
                console.log(e.body.message)
            }
        }

get saveButtonLabel() {
            return this.isSaveDisabled ? 'Saving...' : 'Save';
        }

        get maxBeingTowardsSelections() {
  return this.isThirdParty &&
    this.collectionMethod === 'Collected under Bloom Name'
    ? 1
    : undefined;
}

    }