import { LightningElement, api, wire, track } from 'lwc';
import getAllProjects from '@salesforce/apex/LeasingOrderController.getAllProjectsForLeasing';
import getAllBuildings from '@salesforce/apex/LeasingOrderController.getAllBuildings';
import getUnitDetails from '@salesforce/apex/LeasingOrderController.getUnitDetails';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';
import { refreshApex } from 'lightning/uiRecordApi';
import getsObjectType from '@salesforce/apex/LeasingOrderController.getsObjectType';
import getLeasingoffers from '@salesforce/apex/LeasingOrderController.getLeasingoffers';
import getOfferLineDiscountSum from '@salesforce/apex/LeasingOrderController.getOfferLineDiscountSum';
import saveEscalationSplits from '@salesforce/apex/LeasingOrderController.insertEscalationSchedules';
import getLeasingDetails from '@salesforce/apex/LeasingOrderController.getLeasingDetails';
import createRenewalLeaseingOrder from '@salesforce/apex/LeasingOrderController.createRenewalLeasingOrder';
import generatePDF from '@salesforce/apex/LeasingOrderController.generatePDF';
import { getRecordNotifyChange } from 'lightning/uiRecordApi';
import hasEditPermission from '@salesforce/apex/LeasingOrderController.hasEditPermission';
import isRenewalDateAlreadyExists from '@salesforce/apex/LeasingOrderController.isRenewalDateAlreadyExists';
import getPaymentPlanPreview from '@salesforce/apex/LeasingOrderController.getPaymentPlanPreview';
import savePaymentPlanPreview from '@salesforce/apex/LeasingOrderController.savePaymentPlanPreview';

export default class RenewalLeaseAction extends NavigationMixin(LightningElement) {
    @track currentStage = 'Select Unit';
    @track isSubmissionLoading = false;
    @track recordProjectId;
    @track recordBuildingId;
    @track recordUnitId;
    @track hasError = false;
    @track relatedPartyBloomHolding = false;
    @track currentStep = 'step1';
    @track ejariPct;
    @track adminFeePct;
    @track serviceChargePct;
    @track securityDepositPct;
    @track selectedBedrooms = '';
    @track selectedPropertyType = '';
    @track searchUnitNumber = '';
    @track projectName;
    @track projectLocation
    // gracePeriodMap = new Map();
    //@track gracePeriod = 0;
    @track gracePeriod_;
    oppId;
    @track leasingContractMonths_;
    @track additionalSecurityDeposit
    @track propertyId;

    @track collectionMethod = '';
  @track isThirdPartyUnit = false;
  @track landlordSAPBPNumber = '';
  @track securityDepositPayableTo = 'Bloom';
  @track pmaStartDate = '';
  @track pmaEndDate = '';
  @track paymentPlanOptions = [];
  @track calculationMethod = 'Daily';
  @track previewStartDate;
@track previewEndDate;
@track paymentPlanPreview = [];
@track previewAnnualAmount = 0;
@track previewPerMonthRent = 0;
@track previewPerDayRent = 0;
@track previewLoading = false;
  async loadPaymentPlanPreview() {
  if (!this.previewStartDate) {
    this.showToast(
      'Warning',
      'Please select a Payment Plan Start Date.',
      'warning'
    );
    return;
  }
  if (!this.selectedPaymentPlanId) {
    this.showToast(
      'Warning',
      'Please select a Payment Plan.',
      'warning'
    );
    return;
  }
  this.previewLoading = true;
  try {
    const previewData = {
      appliedAnnualRent: this.appliedAnnualRent,
      rentalAfterDiscount: this.rentalAfterDiscount,
      paymentPlanId: this.selectedPaymentPlanId,
      leasingContractMonths: this.leasingContractMonths,
      gracePeriod: this.gracePeriod_
    };
    const result =
      await getPaymentPlanPreview({
        inputData: JSON.stringify(previewData),
        calculationMethod: this.calculationMethod,
        selectedStartDate: this.previewStartDate
      });
    this.paymentPlanPreview = (result.rows || []).map((row, index) => ({
  ...row,
  isFirstRow: index === 0,
  // Keep full precision for calculations
  perMonthRent: Number(row.perMonthRent || 0),
  perDayRent: Number(row.perDayRent || 0),
  // Format only for display
  formattedInstallmentAmount: this.formatAmount(row.installmentAmount),
  formattedPerMonthRent: this.formatAmount(row.perMonthRent),
  formattedPerDayRent: this.formatAmount(row.perDayRent),
  formattedAnnualAmount: this.formatAmount(row.annualAmount)
}));
    this.previewEndDate =
      result.endDate;
    this.previewAnnualAmount =
      result.annualAmount;
    this.previewPerMonthRent =
      result.perMonthRent;
    this.previewPerDayRent =
      Number(result.perDayRent || 0).toFixed(2);
    /*
     * IMPORTANT:
     * The Preview Start Date becomes the actual
     * Leasing Order Start Date.
     */
    this.leasingStartDate =
      this.previewStartDate;
    this.leasingEndDate =
      result.endDate;
    console.log(
      'Payment Plan Preview:',
      JSON.stringify(result)
    );
  } finally {
    this.previewLoading = false;
  }
}
get is12MonthContract() {
 return Number(this.leasingContractMonths) === 12;
}
formatAmount(value) {
 const amount = Number(value || 0);
 return amount.toLocaleString('en-US', {
  minimumFractionDigits: 2,
  maximumFractionDigits: 2
 });
}
get formattedTotalInstallmentAmount() {
 return this.formatAmount(this.totalInstallmentAmount);
}
get formattedPreviewAnnualAmount() {
 return this.formatAmount(this.previewAnnualAmount);
}
get formattedPreviewPerMonthRent() {
 return this.formatAmount(this.previewPerMonthRent);
}
get formattedPreviewPerDayRent() {
 return this.formatAmount(this.previewPerDayRent);
}
get totalInstallmentAmount() {
 return this.paymentPlanPreview.reduce(
  (total, row) => total + Number(row.installmentAmount || 0),
  0
 ).toFixed(2);
}
get isResidentialUnit() {
  return this.selectedUnit?.PropertyUsage__c === 'Residential';
}
handlePaymentPlanStartDateChange(event) {
  const newStartDate = event.detail.value;
  const rowName = event.target.dataset.name;
  if (!newStartDate) {
    return;
  }
  const row = this.paymentPlanPreview.find(
    item => item.name === rowName
  );
  if (!row) {
    return;
  }
  // Start Date cannot be after End Date
  if (
    row.paymentEndDate &&
    newStartDate > row.paymentEndDate
  ) {
    event.target.setCustomValidity(
      'Payment Start Date cannot be after Payment End Date.'
    );
    event.target.reportValidity();
    return;
  }
  event.target.setCustomValidity('');
  const startDate = this.parseLocalDate(newStartDate);
  const endDate = this.parseLocalDate(row.paymentEndDate);
  // Calculate number of days including both start and end dates
  const daysInPaymentPlan =
    Math.floor(
      (endDate - startDate) / (1000 * 60 * 60 * 24)
    ) + 1;
  let installmentAmount;
  let monthsInPaymentPlan = row.monthsInPaymentPlan;
  if (this.calculationMethod === 'Daily') {
    // Daily calculation
    installmentAmount =
      Number(row.perDayRent || 0) *
      daysInPaymentPlan;
    installmentAmount =
      Number(installmentAmount.toFixed(2));
  } else {
    // Monthly calculation
    monthsInPaymentPlan =
      this.calculateMonthsBetweenDates(
        startDate,
        endDate
      );
    installmentAmount =
      Number(row.perMonthRent || 0) *
      monthsInPaymentPlan;
    installmentAmount =
      Number(installmentAmount.toFixed(2));
  }
  const currentRowIndex = this.paymentPlanPreview.findIndex(
  item => item.name === rowName
);
this.paymentPlanPreview = this.paymentPlanPreview.map((item, index) => {
  // Previous Payment Plan End Date
  // should be one day before the changed row Start Date
if (index === currentRowIndex - 1) {
  // Previous row start date
  const previousStartDate =
    this.parseLocalDate(item.paymentStartDate);
  // Previous row end date = current row start date - 1 day
  const previousEndDate =
    this.parseLocalDate(newStartDate);
  previousEndDate.setDate(
    previousEndDate.getDate() - 1
  );
  // Format date without using toISOString()
  const formattedPreviousEndDate =
    `${previousEndDate.getFullYear()}-${String(previousEndDate.getMonth() + 1).padStart(2, '0')}-${String(previousEndDate.getDate()).padStart(2, '0')}`;
  // Calculate days for previous row
  const previousDaysInPaymentPlan =
    Math.floor(
      (previousEndDate - previousStartDate) /
      (1000 * 60 * 60 * 24)
    ) + 1;
  let previousMonthsInPaymentPlan;
  let previousInstallmentAmount;
  if (this.calculationMethod === 'Daily') {
    // Daily calculation
    previousMonthsInPaymentPlan =
      item.monthsInPaymentPlan;
    previousInstallmentAmount =
      Number(
        (
          Number(item.perDayRent || 0) *
          previousDaysInPaymentPlan
        ).toFixed(2)
      );
  } else {
    // Monthly calculation
    previousMonthsInPaymentPlan =
      this.calculateMonthsBetweenDates(
        previousStartDate,
        previousEndDate
      );
    previousInstallmentAmount =
      Number(
        (
          Number(item.perMonthRent || 0) *
          previousMonthsInPaymentPlan
        ).toFixed(2)
      );
  }
  return {
    ...item,
    paymentEndDate: formattedPreviousEndDate,
    daysInPaymentPlan:
      previousDaysInPaymentPlan,
    monthsInPaymentPlan:
      previousMonthsInPaymentPlan,
    installmentAmount:
      previousInstallmentAmount,
      formattedInstallmentAmount:
    this.formatAmount(previousInstallmentAmount)
  };
}
  // Current Payment Plan row
  if (item.name === rowName) {
    return {
      ...item,
      // User changed Start Date
      paymentStartDate: newStartDate,
      // Due Date follows Start Date
      dueDate: newStartDate,
      // Current row End Date remains unchanged
      paymentEndDate: item.paymentEndDate,
      // Recalculated values
      daysInPaymentPlan: daysInPaymentPlan,
      monthsInPaymentPlan: monthsInPaymentPlan,
      installmentAmount: installmentAmount,
      formattedInstallmentAmount:
    this.formatAmount(installmentAmount)
    };
  }
  return item;
});
  console.log(
    'Updated Payment Plan Preview:',
    JSON.stringify(this.paymentPlanPreview)
  );
}
parseLocalDate(dateString) {
  const [year, month, day] = dateString.split('-').map(Number);
  return new Date(
    year,
    month - 1,
    day
  );
}
calculateMonthsBetweenDates(startDate, endDate) {
  if (!startDate || !endDate || endDate < startDate) {
    return 0;
  }
  let months =
    (endDate.getFullYear() - startDate.getFullYear()) * 12 +
    (endDate.getMonth() - startDate.getMonth());
  // If the start date is the first of the month,
  // count the starting month as a complete month.
  if (startDate.getDate() === 1) {
    months += 1;
  } else if (endDate.getDate() >= startDate.getDate()) {
    months += 1;
  }
  return Math.max(months, 1);
}
get isDailyCalculation() {
  return this.calculationMethod === 'Daily';
}
get isMonthlyCalculation() {
  return this.calculationMethod === 'Monthly';
}
get dailyButtonVariant() {
  return this.isDailyCalculation ? 'brand' : 'neutral';
}
get monthlyButtonVariant() {
  return this.isMonthlyCalculation ? 'brand' : 'neutral';
}
handleCalculationMethodChange(event) {
  this.calculationMethod =
    event.target.dataset.method;
  this.loadPaymentPlanPreview()
    .catch(error => {
      console.error(
        'Calculation Method Error:',
        error
      );
      this.showToast(
        'Error',
        error?.body?.message ||
        'Unable to recalculate Payment Plan.',
        'error'
      );
    });
}
handlePreviewStartDateChange(event) {
  this.previewStartDate =
    event.detail.value;
  this.leasingStartDate =
    this.previewStartDate;
  this.loadPaymentPlanPreview()
    .catch(error => {
      console.error(
        'Start Date Change Error:',
        error
      );
      this.showToast(
        'Error',
        error?.body?.message ||
        'Unable to recalculate Payment Plan.',
        'error'
      );
    });
}
handleBackFromEscalation() {
  if (this.isResidentialUnit) {
    // Residential: Stage 5 → Rent Preview (Stage 4)
    this.currentStep = 'step4';
  } else {
    // Commercial/Retail: Stage 4 → Fee Details (Stage 3)
    this.currentStep = 'step3';
  }
}
get showStage5Progress() {
  return this.isResidentialUnit;
}
handleNextStage5() {
  if (!this.paymentPlanPreview.length) {
    this.showToast(
      'Warning',
      'Please generate the Payment Plan Preview before continuing.',
      'warning'
    );
    return;
  }
  this.currentStep = 'step5';
}
get isEscalationScreenSelected() {
  return (
    (this.currentStep === 'step4' && !this.isResidentialUnit) ||
    (this.currentStep === 'step5' && this.isResidentialUnit)
  );
}
handleBackStage4() {
  this.currentStep = 'step3';
}
get isStage4EscalationSelected() {
  return (
    this.currentStep === 'step4' &&
    !this.isResidentialUnit
  );
}
get isStage5Selected() {
  return (
    this.currentStep === 'step5' &&
    this.isResidentialUnit
  );
}
  get isSubmittedToLandlord() {
    return this.isThirdPartyUnit && this.collectionMethod === 'Submitted to Landlord';
  }
  get collectionMethodOptions() {
    return [
      { label: 'Collected under Bloom Name', value: 'Collected under Bloom Name' },
      { label: 'Submitted to Landlord', value: 'Submitted to Landlord' }
    ];
  }
  handleCollectionMethodChange(event) {
    this.collectionMethod = event.detail.value;
    if (this.collectionMethod === 'Submitted to Landlord') {
      this.securityDepositPayableTo = 'Landlord';
    } else {
      this.securityDepositPayableTo = 'Bloom';
    }
  }

  get leasingStartDateFormatted() {
    if (!this.leasingStartDate) return '';
    const parts = this.leasingStartDate.split('-');
    if (parts.length === 3) {
      return `${parts[2]}/${parts[1]}/${parts[0]}`;
    }
    return this.leasingStartDate;
  }

    get hasPmaDateMismatch() {
        if (!this.isThirdPartyUnit || !this.pmaStartDate || !this.leasingStartDate) {
            return false;
        }
        return this.leasingStartDate < this.pmaStartDate;
    }

    get pmaStartDateFormatted() {
        if (!this.pmaStartDate) return '';
        const parts = this.pmaStartDate.split('-');
        if (parts.length === 3) return `${parts[2]}/${parts[1]}/${parts[0]}`;
        return this.pmaStartDate;
    }

    get pmaEndDateFormatted() {
        if (!this.pmaEndDate) return '';
        const parts = this.pmaEndDate.split('-');
        if (parts.length === 3) return `${parts[2]}/${parts[1]}/${parts[0]}`;
        return this.pmaEndDate;
    }

    get securityDepositPayableToOptions() {
        return [
            { label: 'Bloom', value: 'Bloom' },
            { label: 'Landlord', value: 'Landlord' }
        ];
    }

    autoLoadUnits = true;
    isShortTerm = false;
    get isLongTerm() {
        return !this.isShortTerm;
    }

    handleStepClick(event) {
        const selectedStep = event.target.value;
        this.currentStep = selectedStep;
    }

    _stylesApplied = false;

    get isEJari_TawtheeqEligible() {
        return (
           true
        );
    }
    connectedCallback() {
        hasEditPermission()
            .then(result => {
                this.isEditable = result;
            })
            .catch(error => {
                console.error('Permission check error:', error);
            });

        // for (let i = 0; i <= 11; i++) {
        //     let key = i * 30;  // multiples of 30
        //     let label =  `${i} Months`;
        //     this.gracePeriodMap.set(key, label);
        // }
    }
    get isReadOnly() {
        return !this.isEditable;
    }

    renderedCallback() {
        if (this._stylesApplied) {
            return;
        }
        window.requestAnimationFrame(() => {
            const outer = this.template.host.closest('div.slds-modal__content');
            if (!outer) {
                return;
            }
            outer.style.maxHeight = '1000px';
            outer.style.overflowY = 'auto';

            const inner = outer.querySelector(
                'div.slds-modal__content.slds-p-around_medium'
            );
            if (inner) {
                inner.style.maxHeight = '';
                inner.style.overflowY = '';
            }

            this._stylesApplied = true;
        });
    }

    get currencyCodeToUse() {
        return this.sObjectRecord?.CurrencyIsoCode || 'AED';
    }

    @track paymentPlanOptions = [
        { label: '1 Installment', value: '1 Installment' },
        { label: '2 Installments', value: '2 Installments' },
        { label: '3 Installments', value: '3 Installments' },
        { label: '4 Installments', value: '4 Installments' },
        { label: '6 Installments', value: '6 Installments' },
        { label: '12 Installments', value: '12 Installments' }
    ];

    @track unitBedRoomsSetList = [
        { label: 'Studio', value: 'Studio' },
        { label: '1', value: '1' },
        { label: '2', value: '2' },
        { label: '3', value: '3' },
        { label: '4', value: '4' },
        { label: '5', value: '5' },
        { label: '6', value: '6' }
    ];

    @track propertyValue = [

        { label: 'Residential', value: 'Residential' },
        { label: 'Commercial', value: 'Commercial' }
    ];

    get isStage1Selected() {

        return this.currentStep === 'step1';
    }
    get isStage2Selected() {

        return this.currentStep === 'step2';
    }
    get isStage3Selected() {

        return this.currentStep === 'step3';
    }
    get isStage4Selected() {
  return (
    this.currentStep === 'step4' &&
    this.isResidentialUnit
  );
}

    get serviceChargeHelpText() {
        return `Project Service Charge is ${this.serviceChargePct}%`;
    }
    get adminFeeHelpText() {
        return `Project Admin Fee is ${this.adminFeePct}%`;
    }
    get ejariFeeHelpText() {
        return `This is applicable only for Dubai Projects`;
    }
    get securityDepositHelpText() {
        return `Project Security Deposit is ${this.securityDepositPct}%`;
    }

    get stage1Class() {
        return this.getStageClass('Select Unit');
    }
    get stage2Class() {
        return this.getStageClass('Payment Plan');
    }
    get stage3Class() {
        return this.getStageClass('Escalation Schedule');
    }

    //pranav
    get options() {
        let nums = [];
        //nums.push({label:'0 Months', value:'0'});
        for (let i = 0; i <= 11; i++) {
            nums.push({ label: i.toString() + ' Months', value: i.toString()});
        }
        return nums;
    }

    getStageClass(stage) {
        if (stage === this.currentStage) {
            return 'slds-path__item slds-is-current slds-is-active';
        } else if (
            this.getStageIndex(stage) < this.getStageIndex(this.currentStage)
        ) {
            return 'slds-path__item slds-is-complete';
        } else {
            return 'slds-path__item';
        }
    }

    getStageIndex(stage) {
        const stages = ['Select Unit', 'Payment Plan', 'Escalation Schedule'];
        return stages.indexOf(stage);
    }

    handleStageClick(event) {
        const selectedStage = event.currentTarget.dataset.stage;
        this.currentStage = selectedStage;

        this.dispatchEvent(
            new CustomEvent('stagechange', {
                detail: { selectedStage }
            })
        );
    }

    _recordId;
    @api
    get recordId() {
        return this._recordId;
    }
    set recordId(value) {
        this._recordId = value;
        if (value) {
            console.log('▶️ recordId ready in setter:', value);
            this.getSObjectData();
        }
    }

    wiredLeasingDetails;
    @wire(getLeasingDetails, { recordId: '$recordId' })
    wiredContract(result) {
        this.wiredLeasingDetails = result;    // ← store the wire
        const { data, error } = result;
        if (data) {
            this.projectLocation = data.Unit__r.Project__r.City__c;
            this.leasingContractName = data.Name;
            this.opportunityId = data.Opportunity__c;
            this.recordProjectId = data.Project__c;
            this.recordBuildingId = data.Building__c;
            this.recordUnitId = data.Unit__c;
            this.selectedBedrooms = data.Unit__r.NumberOfBedrooms__c ? String(data.Unit__r.NumberOfBedrooms__c) : '';
            this.selectedPropertyType = data.Unit__r.PropertyUsage__c || '';
            this.searchUnitNumber = data.Unit__r.LeasingUnitNumber__c || '';
           this.selectedUnit = {
        Id: data.Unit__c,
        LeasingAnnualRent__c: data.AnnualRent__c,
        PropertyUsage__c: data.Unit__r?.PropertyUsage__c,
        Project__r: { Name: data.Project__r?.Name },
        IsThirdParty__c: data.Unit__r?.IsThirdParty__c,
        LandlordSAPBPNumber__c: data.Unit__r?.LandlordSAPBPNumber__c,
        PMAStartDate__c: data.Unit__r?.PMAStartDate__c,
        PMAEndDate__c: data.Unit__r?.PMAEndDate__c
      };
      this.collectionMethod = data.CollectionMethod__c || '';
      this.isThirdPartyUnit = data.Unit__r?.IsThirdParty__c === true;
      this.landlordSAPBPNumber = data.Unit__r?.LandlordSAPBPNumber__c || '';
      this.pmaStartDate = data.Unit__r?.PMAStartDate__c || '';
      this.pmaEndDate = data.Unit__r?.PMAEndDate__c || '';
      this.securityDepositPayableTo = data.SecurityDepositPayableTo__c || (this.isThirdPartyUnit ? 'Landlord' : 'Bloom');
      if (this.isThirdPartyUnit && !this.collectionMethod) {
        this.collectionMethod = 'Collected under Bloom Name';
      }
            this.appliedAnnualRent = data.AppliedAnnualRent__c;
            this.discountType = data.DiscountType__c;
            this.combinedDiscountPct = data.DiscountPercentage__c;
            this.rentalAfterDiscount = data.RentalAmountAfterDiscount__c;
            //this.leasingStartDate = data.LeasingStartDate__c;
            let startDate = new Date(data.LeasingEndDate__c); 
            let endDate = new Date(startDate);                  
            endDate.setDate(startDate.getDate() + 1);
            console.log(`endDate>>`,endDate)
            this.leasingStartDate = endDate.toISOString().split('T')[0]; 
            //this.leasingContractMonths = data.LeasingContractMonths__c;
            //this.leasingEndDate = data.LeasingEndDate__c;
            //this.ejariFee = data.EjariTawtheeqFee__c;
            this.ejariFee = 50;
            this.familyStatus = data.FamilyStatus__c;
            this.adminFee = data.AdminFee__c;
            this.securityDepositType = data.SecurityDepositType__c;
            this.serviceCharge = data.ServiceChargeFee__c;
            this.securityDeposit = data.SecurityDeposit__c;
            this.securityDepositPercent = data.SecurityDepositPercent__c;
            this.extraChequeFee = data.ExtraChequeFee__c;
            this.fitOutSecurityDeposit = data.FitOutSecurityDeposit__c;
            //Pranav
            //this.gracePeriod = (data.GracePeriod__c/30).toString();
            //this.leasingContractMonths_ = this.leasingContractMonths - (data.GracePeriod__c/30);
            //this.gracePeriod = this.gracePeriodMap.get(data.GracePeriod__c) ;
            //console.log(`retrivedGracePeriod>>`, this.gracePeriod);
            this.remarks = data.Remarks__c;
            //this.selectedPaymentPlanId = data.PaymentTerm__c;
            this.selectedLeasingOfferId = data.LeasingOffer__c;
            this.discountAmount = data.DiscountAmount__c;
            this.projectName = data.Project__r?.Name || '';
            this.loadLeasingOffers();
            this.isLoading = false;
            this.fetchProjects().catch(err => {
                this.showToast('Error', 'Couldn’t load picklists: ' + err, 'error');
            });
        } else if (error) {
            this.showToast('Error', 'Unable to load contract: ' + error.body.message, 'error');
            this.isLoading = false;
        }
    }
    @track isLoading = true;
    @track projectList = [];
    @track selectedProject = '';
    @track buildingList = [];
    @track selectedBuilding = '';
    @track unitDataTable = [];
    @track unitInventoryDetails = [];
    @track selectedUnits = {};
    @track selectedUnit = null;
    @track leasingStatus = 'Draft';
    @track leasingContractName = '';
    @track isFamily = false;
    @track familyMembers = [];
    @track discountPercentage = '';
    @track leasingEndDate = '';
    @track discountPercentage = 0;
    @track discountAmount = 0;
    @track offerLineDiscountPct = 0;
    @track combinedDiscountPct = 0;
    @track rentalAfterDiscount = null;
    @track isPersonAccount = false;
    @track securityDepositType;
    @track familyStatusType;
    @track securityDepositPercent = 0;
    @track computedSecurityDeposit = 0;
    @track gracePeriod;
    @track ejariFee;
    @track adminFee;
    @track opportunityId;

    securityDeposit = '';
    familyStatus = '';
    pageNumber = 1;
    steps = [];
    @track paymentPlans = [];
    @track selectedPaymentPlanId;

    @track leasingOffers = [];
    @track leasingOfferOptions = [];
    @track selectedLeasingOfferId;
    @track leasingStartDate;
    @track leasingContractMonths;
    @track appliedAnnualRent = 0;

    @track extraChequeFee = 0;
    @track guaranteeCheque = 0;
    @track fitOutSecurityDeposit = 0;
    @track remarks;

    @track discountType;
    SAPConditionFrequency = null;
    SAPAnnualRenewal= null;

    activeSections = ['GeneralDetails', 'FeeDetails'];

    familyStatusOptions = [
        { label: 'Individual', value: 'Individual' },
        { label: 'Family', value: 'Family' }
    ]

    get isSecurityTypeAmount() {
        return this.securityDepositType === 'Amount';
    }
    get isSecurityTypePercent() {
        return this.securityDepositType === 'Percentage';
    }

    accountName;

    async loadPaymentPlans() {
        try {

            const sellingPrice = parseFloat(this.selectedUnit.LeasingAnnualRent__c.toString().replace(/,/g, '')) || 0;

            console.log('this.selectedUnit.LeasingAnnualRent__c---', sellingPrice);
        } catch (error) {
            console.error('Error fetching payment plans:', JSON.stringify(error));

        }
    }

    handleShortTermRenewalChange(event){
        this.isShortTerm = event.target.checked;
        if(!this.isShortTerm){
            this.SAPConditionFrequency = null;
            this.SAPAnnualRenewal= null;
        }
    }

    async loadLeasingOffers() {
        try {
            const offers = await getLeasingoffers();
            this.leasingOffers = offers;
            this.leasingOfferOptions = offers.map(o => ({ label: o.Name, value: o.Id }));
        } catch (error) {
            console.error('Error fetching leasing offers', error);
        }
    }

    handlePaymentPlanChange(event) {
        this.selectedPaymentPlanId = event.detail.value;
        this.loadLeasingOffers();
    }
    async handleLeasingOfferChange(event) {
        this.selectedLeasingOfferId = event.detail.value;
        await this.fetchOfferLineDiscount(this.selectedLeasingOfferId);
        this.computeRentalAfterDiscount();
    }
    async fetchOfferLineDiscount(offerId) {
        if (!offerId) {
            this.offerLineDiscountPct = 0;
            return;
        }
        try {
            const sumPct = await getOfferLineDiscountSum({ leasingOfferId: offerId });
            this.offerLineDiscountPct = sumPct != null ? Number(sumPct) : 0;
        } catch (error) {
            console.error('Error fetching offer‐line discount:', error);
            this.offerLineDiscountPct = 0;
        }
    }

    computeRentalAfterDiscount() {
        if (!this.selectedUnit) {
            this.rentalAfterDiscount = null;
            this.combinedDiscountPct = 0;
            return;
        }
        if (this.appliedAnnualRent) {
            this.rentalAfterDiscount = Number(this.appliedAnnualRent);
        } else {
            this.rentalAfterDiscount = Number(this.selectedUnit.LeasingAnnualRent__c);
        }



        const baseRent = this.rentalAfterDiscount;

        const userPct = Number(this.discountPercentage) || 0;

        const flatAmt = Number(this.discountAmount) || 0;
        console.log('flatAmt::', flatAmt);
        console.log('userPct::', userPct);
        let totalPct = userPct;
        totalPct = Math.max(0, Math.min(100, totalPct));
        const afterPct = (baseRent * (100 - totalPct)) / 100;
        const afterTotal = afterPct - flatAmt;
        console.log('afterTotal::', afterTotal);


        this.combinedDiscountPct = totalPct;
        this.rentalAfterDiscount = afterTotal < 0 ? 0 : afterTotal;
        console.log('this.rentalAfterDiscount::::', this.rentalAfterDiscount);


        this.computedSecurityDeposit = this.securityDepositType === 'Percentage'
            ? (this.securityDepositPercent * this.rentalAfterDiscount) / 100
            : Number(this.securityDeposit) || 0;

        this.recalcChargesFromApplied();
    }


    fetchProjects() {
        return getAllProjects()
            .then(data => {
                this.projectList = data.map(p => ({
                    label: p.label,
                    value: p.value,
                    ejariPct: parseFloat(p.ejariFee) || 0,
                    adminFeePct: parseFloat(p.adminFee) || 0,
                    serviceChargePct: parseFloat(p.serviceCharge) || 0,
                    securityDepositPct: parseFloat(p.securityDeposit) || 0
                }));
                if (this.recordProjectId) {
                    this.selectedProject = this.recordProjectId;
                    this.selectedBuilding = this.recordBuildingId;
                    const pre = this.projectList.find(x => x.value === this.recordProjectId);
                    if (pre) {
                        this.ejariPct = pre.ejariPct;
                        this.adminFeePct = pre.adminFeePct;
                        this.serviceChargePct = pre.serviceChargePct;
                        this.securityDepositPct = pre.securityDepositPct;
                        this.recalcChargesFromApplied();
                    }
                }
                return this.fetchBuildings();
            });
    }


    fetchBuildings() {
        return getAllBuildings({ projectId: this.selectedProject })
            .then((all) => {
                this.buildingList = all.map(b => ({ label: b.label, value: b.value }));
                if (this.recordBuildingId) {
                    this.selectedBuilding = this.recordBuildingId;
                }
                if (this.autoLoadUnits) {
                    this.autoLoadUnits = false;
                    return this.fetchUnitDetails();
                }
            });
    }

    fetchUnitDetails() {
        return getUnitDetails({
            buildingsId: this.selectedBuilding,
            bedrooms: this.selectedBedrooms,
            propertyType: this.selectedPropertyType,
            unitNumber: this.searchUnitNumber,
            selectedUnitId: this.recordUnitId
        })
            .then(res => {
                this.unitDataTable = res.unitDetailList.map(item => ({
                    unitDetails: item.unitDetails,
                    isSelected: item.unitDetails.Id === this.recordUnitId
                }));
                this.unitInventoryDetails = this.unitDataTable;
                const pre = this.unitDataTable.find(r => r.isSelected);
                if (pre) {
                    this.selectedBedrooms = String(pre.unitDetails.NumberOfBedrooms__c);
                    this.selectedPropertyType = pre.unitDetails.PropertyUsage__c;
                    this.searchUnitNumber = pre.unitDetails.LeasingUnitNumber__c;
                }
            })
            .catch(err => {
                this.showToast('Error loading units', err.message, 'error');
            });
    }
    get isPercentage() {
        return this.discountType === 'Percentage';
    }
    get isAmount() {
        return this.discountType === 'Amount';
    }

    get showFamilyStatus() {
        return (
            this.selectedUnit &&
            this.selectedUnit.PropertyUsage__c === 'Residential'
        );
    }

    get showCommercialFields() {
        return this.selectedUnit?.PropertyUsage__c === 'Commercial';
    }

    handleProjectChange(event) {
        this.selectedProject = event.detail.value;
        this.recordBuildingId = null;
        this.recordUnitId = null;

        const proj = this.projectList.find(p => p.value === this.selectedProject);
        if (proj) {
            this.ejariPct = proj.ejariPct;
            this.adminFeePct = proj.adminFeePct;
            this.serviceChargePct = proj.serviceChargePct;
            this.securityDepositPct = proj.securityDepositPct;
            this.projectName = proj.label;

        } else {
            this.ejariFee = this.adminFee = this.serviceCharge = 0;
            this.projectName = '';
        }

        this.fetchBuildings();
    }


    handleBuildingChange(event) {
        this.selectedBuilding = event.detail.value;
        this.recordUnitId = null;
        this.selectedBedrooms = '';
        this.selectedPropertyType = '';
        this.fetchUnitDetails();
    }

    handleUnitSearch(event) {
        let key = event.target.value;

        window.clearTimeout(this.timer)
        this.timer = setTimeout(() => {
            this.handleUnitSearchHandler(key);
        }, 500)
    }

    handleUnitSearchHandler(keyword) {
        this.unitDataTable = this.unitInventoryDetails;
        if (!this.unitDataTable) {
            console.warn("No unit data available.");
            return;
        }

        if (keyword) {
            this.unitDataTable = this.unitDataTable.filter(unit =>
                unit.unitDetails.Name.toLowerCase().includes(keyword.toLowerCase())
            );
        } else {
            this.handleFilterChange();
        }

        this.noDataavailable = this.unitDataTable.length === 0;
    }

    handleFilterChange() {
        this.unitDataTable = this.unitInventoryDetails;
        if (!this.unitDataTable || this.unitDataTable.length === 0) {
            console.warn('No unit data available to filter.');
            return;
        }

        let filteredData = [];
        let searchFields = this.template.querySelectorAll('.unitFilter');


        this.unitDataTable.forEach(unit => {
            let match = true;

            searchFields.forEach(field => {
                let fieldValue = field.value?.trim();
                let fieldApi = field.dataset.fieldApi;

                if (fieldValue && String(unit.unitDetails[fieldApi]) !== fieldValue) {
                    match = false;
                }
            });

            if (match) {
                let tempUnit = { ...unit };
                tempUnit.isSelected = !!this.selectedUnits[tempUnit.unitDetails.Id]?.selectionStatus;
                filteredData.push(tempUnit);
            }
        });

        this.unitDataTable = filteredData;
        console.log(`Filtered units count: ${filteredData.length}`);
    }

    handleRowSelect(event) {

        const unitId = event.target.dataset.id;


        this.selectedUnits[unitId] = event.target.checked;

        this.selectedUnit = this.unitDataTable.find(u => u.unitDetails.Id === unitId)?.unitDetails || null;

        if (this.selectedUnit) {
            this.isPersonAccount = !!this.selectedUnit.ActiveTenant__r?.IsPersonAccount;
            this.projectName = this.selectedUnit.Project__r?.Name
                || this.projectName
                || '';
        }

        const picked = event.target.dataset.id;
        this.unitDataTable = this.unitDataTable.map(r => ({
            ...r,
            isSelected: r.unitDetails.Id === picked
        }));

        this.selectedUnit = this.unitDataTable.find(r => r.isSelected)?.unitDetails || null;

        if (this.selectedUnit) {
            this.leasingContractName = `${this.accountName} - ${this.selectedUnit.LeasingUnitNumber__c}`;
            this.isThirdPartyUnit = this.selectedUnit.IsThirdParty__c === true;
            this.landlordSAPBPNumber = this.selectedUnit.LandlordSAPBPNumber__c || '';
            this.pmaStartDate = this.selectedUnit.PMAStartDate__c || '';
            this.pmaEndDate = this.selectedUnit.PMAEndDate__c || '';
            if (this.isThirdPartyUnit && !this.collectionMethod) {
                this.collectionMethod = 'Collected under Bloom Name';
            } else if (!this.isThirdPartyUnit) {
                this.collectionMethod = '';
                this.pmaStartDate = '';
                this.pmaEndDate = '';
            }
            if (this.isThirdPartyUnit) {
                if (!this.securityDepositPayableTo) {
                    this.securityDepositPayableTo = (this.collectionMethod === 'Submitted to Landlord') ? 'Landlord' : 'Bloom';
                }
            } else {
                this.securityDepositPayableTo = 'Bloom';
            }
        }
        this.appliedAnnualRent = Number(this.selectedUnit?.LeasingAnnualRent__c) || 0;
        this.recalcChargesFromApplied();
        this.discountType = undefined;
        if (this.wiredLeasingDetails?.data) {
            if (this.wiredLeasingDetails.data.Extra_Cheque_Fee__c != null) {
                this.extraChequeFee = this.wiredLeasingDetails.data.Extra_Cheque_Fee__c;
            }
            if (this.wiredLeasingDetails.data.Fit_Out_Security_Deposit__c != null) {
                this.fitOutSecurityDeposit = this.wiredLeasingDetails.data.Fit_Out_Security_Deposit__c;
            }
        }
    }




    get noDataavailable() {
        return this.unitDataTable.length === 0;
    }
    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    getSObjectData() {
        getsObjectType({ recordID: this.recordId })
            .then(data => {
                const objType = Object.keys(data)[0];
                this.sObjectRecordType = objType;
                this.sObjectRecord = data[objType];

                switch (objType) {
                    case 'LeasingOrder__c':
                        this.accountName = this.sObjectRecord.Account__r.Name;
                        this.oppId = this.sObjectRecord.Opportunity__c;
                        break;
                }
                console.log(' this.sObjectRecord.Opportunity__c:::', this.sObjectRecord.Opportunity__c);
                 console.log(' t this.oppId:::', this.oppId);
                this.isLoading = false;
            })
            .catch(error => {
                this.showToast('Error', 'Unable to load context: ' + error.body?.message, 'error');
                this.isLoading = false;
            });
    }



    handleNext(event) {
        if (!this.selectedUnit) {
            this.dispatchEvent(new ShowToastEvent({ title: "Error", message: "Please select a unit!", variant: "error" }));
            return;
        }

        this.currentStep = 'step2';
    }

    handleBacktStage2(event) {
        this.currentStep = 'step2'
        console.log('showRentSchedule---', this.showRentSchedule)
        console.log('this.isStage3Selected---', this.isStage3Selected)
    }
async handleNextStage3(event) {

    const allValid = [...this.template.querySelectorAll('.validate')]
        .reduce((validSoFar, inputCmp) => {
            return validSoFar && inputCmp.reportValidity();
        }, true);

    if (!allValid) {
        return;
    }

    if (this.isThirdPartyUnit && !this.collectionMethod) {
        this.showToast(
            'Validation Error',
            'Please select a Collection Method for 3rd Party Managed Unit.',
            'error'
        );
        return;
    }

    if (this.hasPmaDateMismatch) {
        this.showToast(
            'Warning',
            `The Leasing Start Date (${this.leasingStartDateFormatted}) is earlier than the Property Management Agreement (PMA) Start Date (${this.pmaStartDateFormatted}). Please verify the agreement dates before proceeding.`,
            'warning'
        );
    }

    // Make sure dates are available before validation
    if (!this.leasingStartDate || !this.leasingEndDate) {
        this.showToast(
            'Warning',
            'Please enter Leasing Start Date and Leasing End Date.',
            'warning'
        );
        return;
    }

    try {

        const dateExists = await isRenewalDateAlreadyExists({
            masterLeasingOrderId: this.recordId,
            leasingStartDate: this.leasingStartDate,
            leasingEndDate: this.leasingEndDate
        });

        if (dateExists) {

            this.showToast(
                'Warning',
                'A Renewal Leasing Order already exists for the selected Leasing Start Date and Leasing End Date. Please select different dates.',
                'warning'
            );

            // Stay on Stage 2
            this.currentStep = 'step2';

            return;
        }

        // Dates are unique - proceed to next stage
        this.currentStep = 'step3';

    } catch (error) {

        console.error(
            'Error validating renewal dates:',
            JSON.stringify(error)
        );

        this.showToast(
            'Error',
            'Unable to validate Renewal Leasing Order dates. Please try again.',
            'error'
        );
    }
}
   async handleNextStage4(event) {
  const allValid = [...this.template.querySelectorAll('.validate')]
    .reduce((validSoFar, inputCmp) => {
      return validSoFar && inputCmp.reportValidity();
    }, true);
  if (!allValid) {
    return;
  }
  try {
    this.previewStartDate =
      this.leasingStartDate;
    await this.loadPaymentPlanPreview();
    this.currentStep = this.isResidentialUnit
  ? 'step4'
  : 'step4';
  } catch (error) {
    console.error(
      'Payment Plan Preview Error:',
      error
    );
    this.showToast(
      'Error',
      error?.body?.message ||
      'Unable to generate Payment Plan Preview.',
      'error'
    );
  }
}
    handleBackStage1(event) {
        this.currentStep = 'step1'
    }



    handleFamilyStatusChange(event) {
        this.familyStatus = event.target.value;
        this.isFamily = event.target.value === 'Family';
        if (!this.isFamily) {
            this.familyMembers = [];
        }
    }
    handleFieldChange(event) {
        const rawValue = event.detail?.value;
        const fieldName = event.target.dataset.field || event.target.name;


        let value;
        if (fieldName === 'securityDepositType' || fieldName === 'discountType' || fieldName === 'additionalSecurityDeposit' || fieldName === 'securityDepositPayableTo') {
            value = rawValue;
        } else {
            // value = Number(rawValue) || 0;
            value = rawValue === '' || rawValue === null ? null : Number(rawValue);
        }

        switch (fieldName) {
            case 'leasingStartDate':
            case 'leasingContractMonths':
                this[fieldName] = event.detail.value;
                this.computeEndDate();
                this.leasingContractMonths_ = rawValue - (this.gracePeriod_/30);
                 if (Number(this.leasingContractMonths) === 12) {
    this.calculationMethod = 'Monthly';
  }
                break;

                case 'relatedPartyBloomHolding':
    this.relatedPartyBloomHolding = event.target.checked;
    break;

            case 'discountType':
                this.discountType = event.detail.value;
                // clear out the old inputs
                this.discountPercentage = 0;
                this.discountAmount = 0;
                this.computeRentalAfterDiscount();
                break;

            case 'discountPercentage':
                this.discountPercentage = value;
                this.computeRentalAfterDiscount();
                break;

            case 'discountAmount':
                this.discountAmount = value;
                this.computeRentalAfterDiscount();
                break;

            case 'securityDepositType':
                this.securityDepositType = value;
                this.securityDeposit = 0;
                this.securityDepositPercent = 0;
                this.updateComputedSecurityDeposit();
                break;

            case 'securityDeposit':
                this.securityDeposit = Number(value) || 0;
                break;

            case 'securityDepositPercent':
                this.securityDepositPercent = Number(value) || 0;
                this.updateComputedSecurityDeposit();
                break;

            case 'appliedAnnualRent': {
                let entered = Number(event.detail.value) || 0;
                const minRent = Number(this.selectedUnit.LeasingAnnualRent__c);
                if (entered < minRent) {
                    this.showToast(
                        'Warning',
                        `Applied Annual Rent can’t be less than ${minRent}. Resetting to ${minRent}.`,
                        'warning'
                    );
                    entered = minRent;
                }
                this.appliedAnnualRent = entered;
                this.recalcChargesFromApplied();
                console.log('AJ 1 ::', this.discountAmount);
                console.log('AJ 2 ::', this.discountPercentage);
                this.computeRentalAfterDiscount();
                break;
            }

            case 'extraChequeFee':
                this.extraChequeFee = rawValue === '' ? this.extraChequeFee : Number(rawValue);
                break;
            case 'guaranteeCheque':
                this.guaranteeCheque = value;
                break;
            case 'fitOutSecurityDeposit':
                this.fitOutSecurityDeposit = rawValue === '' ? this.fitOutSecurityDeposit : Number(rawValue);
                break;
            case 'gracePeriod':
                //this.gracePeriod = value;
                this.gracePeriod_ = parseInt(rawValue,10)*30;
                this.leasingContractMonths_ = this.leasingContractMonths - parseInt(rawValue,10);
                this.gracePeriod = rawValue;
                break;
            case 'serviceCharge':
                this.serviceCharge = value;
                break;
            case 'adminFee':
                this.adminFee = value;
                break;
            case 'ejariFee':
                this.ejariFee = value;
                break;

            case 'additionalSecurityDeposit':
                this.additionalSecurityDeposit = Number(value) || 0;
                break;
            case 'PropertyId':
                this.propertyId = rawValue;
                console.log(`propId>>`, this.propertyId)
            break;

            case 'SAPConditionFrequency':
                this.SAPConditionFrequency = rawValue;
            break;

            case 'SAPAnnualRenewal':
                this.SAPAnnualRenewal = rawValue;
            break;

            case 'LeasingEndDate':
                this.leasingEndDate = rawValue;
                if(this.isShortTerm)
                    this.computeContractMonths();
            break;

            case 'securityDepositPayableTo':
                this.securityDepositPayableTo = value;
                break;

            default:
                this[fieldName] = event.detail.value;
        }


    }


    async handleSave() {

        if (!this.selectedUnit) {
            this.showToast('Error', 'Please select a unit', 'error');
            return;
        }

        if (this.isThirdPartyUnit && !this.collectionMethod) {
            this.showToast('Validation Error', 'Please select a Collection Method for 3rd Party Managed Unit.', 'error');
            this.isSubmissionLoading = false;
            return;
        }

        this.isSubmissionLoading = true;
        if(!this.isShortTerm)
            this.computeEndDate();
        if (!this.projectName && this.selectedUnit?.Project__r?.Name) {
            this.projectName = this.selectedUnit.Project__r.Name;
        }
        const updatedData = {
            opportunityId: this.oppId,
            unitId: this.selectedUnit.Id,
            name: this.leasingContractName,
            project: this.selectedProject,
            building: this.selectedBuilding,
            familyStatus: this.familyStatus,
            relatedPartyBloomHolding: this.relatedPartyBloomHolding,
            annualRent: this.selectedUnit.LeasingAnnualRent__c,
            appliedAnnualRent: this.appliedAnnualRent,
            discountType: this.discountType,
            leasingStartDate: this.leasingStartDate,
            leasingContractMonths: this.leasingContractMonths,
            leasingEndDate: this.leasingEndDate,
            discountType: this.discountType,
            discountAmount: this.isAmount ? this.discountAmount : null,
            discountPercentage: this.combinedDiscountPct,
            rentalAfterDiscount: this.rentalAfterDiscount,
             calculationMethod: this.calculationMethod,
usePreviewPaymentPlan: true,
            familyMembers: this.isFamily ? this.familyMembers : [],
            paymentPlanId: this.selectedPaymentPlanId,
            leasingOfferId: this.selectedLeasingOfferId,
            //securityDeposit: this.computedSecurityDeposit,
            securityDeposit: this.securityDeposit,
            securityDepositType: this.securityDepositType,
            securityDepositPercent: this.securityDepositPercent,
            extraChequeFee: this.extraChequeFee,
            guaranteeCheque: this.guaranteeCheque,
            fitOutSecurityDeposit: this.fitOutSecurityDeposit,
            remarks: this.remarks,
            //gracePeriod: this.gracePeriod,
            gracePeriod: this.gracePeriod_,
            adminFee: this.adminFee,
            ejariFee: this.ejariFee,
            serviceCharge: this.serviceCharge,
            projectName: this.projectName,
            additionalSecurityDeposit : this.additionalSecurityDeposit,
            propertyId : this.propertyId,
            SAPConditionFrequency : this.SAPConditionFrequency,
            SAPAnnualRenewal : this.SAPAnnualRenewal,
            collectionMethod : this.collectionMethod,
            securityDepositPayableTo: this.isSubmittedToLandlord ? (this.securityDepositPayableTo || 'Landlord') : 'Bloom'
        };
        console.log('updatedData--', JSON.stringify(updatedData));
       
        try {
            const leasingContractId = await createRenewalLeaseingOrder({
                contractId: this.recordId,
                inputData: JSON.stringify(updatedData)
            });
            console.log('s '+leasingContractId)
            const child = this.template.querySelector('c-leasing-offer-discount-calculation');
const startDate = new Date(this.leasingStartDate + 'T00:00:00');

const splits = Array.isArray(child?.getSchedule())
    ? child.getSchedule().map(row => {
        const year = Number(row.year);

        const fromDate = new Date(startDate);
        fromDate.setFullYear(fromDate.getFullYear() + (year - 1));

        const toDate = new Date(startDate);
        toDate.setFullYear(toDate.getFullYear() + year);
        toDate.setDate(toDate.getDate() - 1);

        return {
            Year__c: year,
            AnnualRent__c: row.annualRent,
            Escalation__c: row.escalation,
            TotalRent__c: row.totalRent,
            AfterDiscount__c: row.afterDiscount,
            LeasingStartDate__c: this.formatDateLocal(fromDate),
            LeasingEndDate__c: this.formatDateLocal(toDate)
        };
    })
    : [];
            if (splits.length) {
                await saveEscalationSplits({
                    //contractId: this.recordId,
                    contractId: leasingContractId,
                    splits
                });
            }

            await savePaymentPlanPreview({
  contractId: leasingContractId,
  previewJson: JSON.stringify(this.paymentPlanPreview)
});
            // … after your server calls …
            await getRecordNotifyChange([{ recordId: this.recordId }]);
            await generatePDF({ contractId: leasingContractId });

            this.showToast('Success', 'Leasing Contract updated', 'success');
            // close the panel
            this.dispatchEvent(new CloseActionScreenEvent());
            // force a hard refresh of the detail page
            this[NavigationMixin.Navigate](
                {
                    type: 'standard__recordPage',
                    attributes: {
                        // recordId: this.recordId,
                        recordId: leasingContractId,
                        objectApiName: 'LeasingOrder__c',
                        actionName: 'view'
                    }
                },
                true // replace the URL so it actually reloads
            );


            //await updateRecord({ fields: { Id: this.recordId } });
            //getRecordNotifyChange([{ recordId: this.recordId }]);
            // await generatePDF({ contractId: this.recordId });
            this.dispatchEvent(new CloseActionScreenEvent());
        } catch (err) {
            this.showToast('Error', `Update failed: ${err.body?.message || err.body?.pageErrors?.[0]?.message || err}`, 'error');
            console.error(err);
        } finally {
            this.isSubmissionLoading = false;
        }
    }

    showToast(title, msg, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message: msg, variant }));
    }

    navigateToRecordPage(event) {
        const recordId = event.target.dataset.id;
        if (!recordId) return;
        this[NavigationMixin.GenerateUrl]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                objectApiName: 'Unit__c',
                actionName: 'view'
            }
        }).then(url => {
            window.open(url, '_blank');
        });
    }
    get disablPath() {

        return (this.pageNumber == 1 || this.steps == []);
    }

    get showRentSchedule() {
        return Number(this.leasingContractMonths_) > 12;
    }

    get showRentalAfterDiscount() {
        return !this.leasingContractMonths
            || Number(this.leasingContractMonths) <= 12;
    }

    get isStepTwo() {
        return this.pageNumber == 2;
    }

    handleLoadUnits() {
        if (this.selectedBuilding) {
            this.fetchUnitDetails();
        } else {
            this.showToast('Warning', 'Please select a building first', 'warning');
        }
    }
    get isNextDisabled() {
        return !this.selectedUnit;
    }
    handleBack() {

        const allValid = [...this.template.querySelectorAll('.validate')]
            .reduce((validSoFar, inputCmp) => {
                return validSoFar && inputCmp.reportValidity();
            }, true);

        if (allValid) {
            this.currentStep = 'step3'
        }
        // this.currentStep = 'step3'
    }
    handleCancel() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    computeEndDate() {
        if (!this.leasingStartDate) {
            this.leasingEndDate = '';
            return;
        }
        const start = new Date(this.leasingStartDate);
        const months = parseInt(this.leasingContractMonths, 10) || 0;
        start.setMonth(start.getMonth() + months);
        start.setDate(start.getDate() - 1);
        this.leasingEndDate = start.toISOString().slice(0, 10);
    }

    computeContractMonths() {
        if (!this.leasingStartDate || !this.leasingEndDate) return;

        const start = new Date(this.leasingStartDate);
        const end = new Date(this.leasingEndDate);
        const months = (end.getFullYear() - start.getFullYear()) * 12 + (end.getMonth() - start.getMonth());
        
        this.leasingContractMonths = (end.getDate() >= start.getDate() - 1) ? months : months - 1;
    }

    get computedSecurityDeposit() {
        if (this.securityDepositType === 'Percentage') {
            const pct = Number(this.securityDepositPercent) || 0;
            const rent = Number(this.rentalAfterDiscount) || 0;
            return (pct * rent) / 100;
        }
        return this.securityDeposit;
    }

    get securityDepositTypeOptions() {
        return [
            { label: 'Amount', value: 'Amount' },
            { label: 'Percentage', value: 'Percentage' }
        ];
    }
    get familyStatusOptions() {
        return [
            { label: 'Family', value: 'Family' },
            { label: 'Individual', value: 'Individual' }
        ];
    }

    updateComputedSecurityDeposit() {
        if (this.securityDepositType === 'Percentage') {
            const pct = Number(this.securityDepositPercent) || 0;
            const rent = Number(this.rentalAfterDiscount) || 0;
            this.computedSecurityDeposit = (pct * rent) / 100;
        } else {
            this.computedSecurityDeposit = Number(this.securityDeposit) || 0;
        }
    }

    handleToggleValueChange(event) {
        const { name, value, type } = event.detail;
        console.log(`Field: ${name}, Value: ${value}, Type: ${type}`);


        if (name === 'DiscountType') {
            this.discountType = type;

            if (type === 'Amount') {
                console.log('In side 928');
                this.discountAmount = value;
                this.discountPercentage = 0;
                this.computeRentalAfterDiscount();
            } else if (type === 'Percentage') {
                console.log('In side 932');
                this.discountAmount = 0;
                this.discountPercentage = value;
                this.computeRentalAfterDiscount();
            }
        }

        if (name === 'securityDepositType') {
            this.securityDepositType = type;
            if (type === 'Amount') {
                this.securityDeposit = Number(value) || 0;
                this.securityDepositPercent = 0;
                this.updateComputedSecurityDeposit();
            } else if (type === 'Percentage' && name === 'securityDepositType') {
                this.securityDeposit = 0;
                this.securityDepositPercent = Number(value) || 0;
                this.updateComputedSecurityDeposit();
            }
            console.log('securityDepositType ---- ', this.securityDepositType);
            console.log('securityDeposit ----', this.securityDeposit);
            console.log('securityDepositPercent ---', this.securityDepositPercent);
        }
    }

    recalcChargesFromApplied() {
        const rent = Number(this.appliedAnnualRent) || 0;
        const rentAfterDiscount = Number(this.rentalAfterDiscount) || 0;
        const months = Number(this.leasingContractMonths) || 0;

        if (!rentAfterDiscount || months > 12) {
            this.adminFee = (Number(this.adminFeePct) || 0) * rent / 100;
        } else {
            this.adminFee = (Number(this.adminFeePct) || 0) * rentAfterDiscount / 100;
        }
        this.adminFee = 447.62;
    }

            formatDateLocal(date) {
    const yyyy = date.getFullYear();
    const mm = String(date.getMonth() + 1).padStart(2, '0');
    const dd = String(date.getDate()).padStart(2, '0');
    return `${yyyy}-${mm}-${dd}`;
}
}