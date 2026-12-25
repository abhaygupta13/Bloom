import { LightningElement, track, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import FORM_FACTOR from '@salesforce/client/formFactor';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import SALES_OFFER_OBJECT from '@salesforce/schema/OffersPromotions__c'; 
import DIRECT_TYPE_FIELD from '@salesforce/schema/OffersPromotions__c.Direct_Indirect__c';
import getProjects from '@salesforce/apex/SalesOfferController.getProjects';
import getBuildingsByProjectId from '@salesforce/apex/SalesOfferController.getBuildingsByProjectId';
import getUnitModelsByProjectIdAndBuildingId from '@salesforce/apex/SalesOfferController.getUnitModelsByProjectIdAndBuildingId';
import getUnits from '@salesforce/apex/SalesOfferController.getUnits';
import getPaymentPlans from '@salesforce/apex/SalesOfferController.getPaymentPlans';
import generateSalesOffer from '@salesforce/apex/SalesOfferController.generateSalesOffer';
import getOfferTypes from '@salesforce/apex/SalesOfferController.getOfferTypes';
import getOfferPdfBase64 from '@salesforce/apex/SalesOfferController.getOfferPdfBase64';
import createTemporaryOfferPdf from '@salesforce/apex/SalesOfferController.createTemporaryOfferPdf';

const FORM_FACTOR_DESKTOP = 'Large';

export default class SalesOfferAction extends NavigationMixin(LightningElement) {
    isShowModal = false;
    showLoading = false;
    showPreview = false;
    previewUrl;
    createdSalesOffers = [];

    selectedProject;
    selectedBuilding;
    selectedUnitModel;
    selectedUnit = [];
    selectedDirectType;
    selectedOfferType;
    selectedPriceType;
    selectedCustomerType;
    firstName;
    lastName;
    email;
    remarks;
    @api autoOpen = false; 
    @track unitList = [];
    @track allUnits = []; 
    @track projectList = [];
    @track buildingList = [];
    @track unitModelList = [];
    @track paymentPlanList = [];
    @track offerTypeList = [];
    // selectedPaymentPlans is now stored per-unit inside unitList
    @track isUnitTab = true;
    @track isCustomerTab = false;
    @track isConfigurationTab = false;
    phoneNumber = '';
    @track isMobile = false;
    @track directTypeList = [];

    @wire(getObjectInfo, { objectApiName: SALES_OFFER_OBJECT })
    objectInfo;

    @wire(getPicklistValues, {
        recordTypeId: '$objectInfo.data.defaultRecordTypeId',
        fieldApiName: DIRECT_TYPE_FIELD
    })
    wiredDirectType({ data, error }) {
        if (data) {
            this.directTypeList = data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
        } else if (error) {
            console.error('Error fetching Direct Type picklist:', error);
        }
    }

    get priceTypeList() {
        return [
            { label: 'Standard Price', value: 'Standard Price' },
            { label: 'Premium Price', value: 'Premium Price' }
        ];
    }

    connectedCallback() {
        console.log('autoOpen flag => ', this.autoOpen);
        const ua = navigator.userAgent;
        this.isMobile = /sfdcapp/i.test(ua);
        // This component is designed to render directly inside a Lightning tab.
        // Only the unit preview opens in a modal.
        this.isShowModal = false;
        this.doGetProjects(); 
    }

    get hasCreatedSalesOffers() {
        return this.createdSalesOffers.length > 0;
    }

    get columnSize() {
        return this.isMobile ? '12' : '6';
    }

    get isMobileDevice() {
        return this.isMobile || FORM_FACTOR !== FORM_FACTOR_DESKTOP;
    }

    get tableWrapperClass() {
        return this.isConfigurationTab
            ? 'sales-offer-table-wrapper configuration-table-wrapper'
            : 'sales-offer-table-wrapper';
    }

    get modalContainerClass() {
        return this.showPreview
            ? 'slds-modal__container preview-modal-container'
            : 'slds-modal__container';
    }

    get selectedUnitCount() {
        return (this.isConfigurationTab || this.isCustomerTab) ? this.configuredUnitCount : this.selectedUnit.length;
    }

    get configuredUnitCount() {
        return this.unitList.filter(unit => this.selectedUnit.includes(unit.Id) && unit.priceType && unit.selectedPaymentPlans.length > 0).length;
    }

    get selectedUnitLabel() {
        return this.selectedUnitCount === 1 ? 'unit selected' : 'units selected';
    }

    activeConfigurationUnitId = null;

    get isNextDisabled() { return this.selectedUnit.length === 0 }
    get hasUnits() { return Array.isArray(this.unitList) && this.unitList.length > 0; }
    get isConfigurationLocked() {
        return !this.selectedCustomerType /*|| !this.selectedDirectType*/;
    }
    get isConfigurationNextDisabled() {
        return this.isConfigurationLocked || this.configuredUnitCount === 0;
    }
    get showUnitConfiguration() { return this.isUnitTab || this.isConfigurationTab; }
    get visibleUnitList() {
        const visible = this.isConfigurationTab
            ? this.unitList.filter(unit => this.selectedUnit.includes(unit.Id))
            : this.unitList;
        return visible.map(unit => ({
            ...unit,
            configurationRowClass: `slds-hint-parent sales-offer-unit-row${this.isConfigurationTab && this.isConfigurationLocked ? ' configuration-row-locked' : ''}${unit.Id === this.activeConfigurationUnitId ? ' configuration-row-active' : ''}`
        }));
    }

    get customerTypeList() {
        return [
            { label: 'CORPORATE', value: 'CORPORATE' },
            { label: 'STAFF', value: 'STAFF' },
            { label: 'BULK', value: 'BULK' },
            { label: 'NORMAL', value: 'NORMAL' },
            { label: 'BULK SPECIAL', value: 'BULK SPECIAL' },
            { label: 'CORPORATE ADIB', value: 'CORPORATE ADIB' }
        ];
    }

    /*get isOfferTypeDisabled() {
        return !this.selectedDirectType;
    }*/
    
    resetModal() {
        this.selectedProject = null;
        this.selectedUnitModel = null;
        this.selectedCustomerType = null;
        this.selectedDirectType = null;
        this.selectedUnit = [];
        this.selectedOfferType = null;
        this.selectedPriceType = null;
        this.unitList = [];
        this.firstName = '';
        this.lastName = '';
        this.email = '';
        this.remarks = '';
        this.showPreview = false;
        this.previewUrl = null;
        this.createdSalesOffers = [];

        // reset tab flags
        this.isUnitTab = true;
        this.isCustomerTab = false;
        this.isConfigurationTab = false;
        this.phoneNumber = '';
    }

    handleOpenModal() {
        this.resetModal();
        this.isUnitTab = true;
        this.isConfigurationTab = false;
        this.isCustomerTab = false;
        this.doGetProjects();
        this.isShowModal = true;
    }

    handleCloseModal() {
         this.resetModal();              
        this.isUnitTab = true;
        this.isConfigurationTab = false;
        this.isCustomerTab = false;
        this.isShowModal = false;
    }

    handleUnitCheckboxChange(event) {
        const unitId = event.target.dataset.id;
        const checked = event.target.checked;
        this.selectedUnit = checked
            ? [...new Set([...this.selectedUnit, unitId])]
            : this.selectedUnit.filter(id => id !== unitId);

        // Keep the visible list and search source in sync. Otherwise searching
        // can restore an old copy of a unit with a stale unchecked state.
        this.unitList = this.unitList.map(unit =>
            unit.Id === unitId ? { ...unit, isSelected: checked } : unit
        );
        this.allUnits = this.allUnits.map(unit =>
            unit.Id === unitId ? { ...unit, isSelected: checked } : unit
        );
    }

    goToConfigurationTab() {
        /*if (!this.selectedDirectType) { this.showErrorMessage('Please select Direct/Indirect.'); return; }*/
        if (!this.selectedUnit.length) { this.showErrorMessage('Please select at least one unit.'); return; }
        this.isUnitTab = false;
        this.isConfigurationTab = true;
        this.isCustomerTab = false;
    }

    goToCustomerTab() {
        if (!this.configuredUnitCount) { this.showErrorMessage('Please select a Price Type and at least one Payment Plan for one or more units.'); return; }
        this.isUnitTab = false;
        this.isConfigurationTab = false;
        this.isCustomerTab = true;
    }

    goToUnitTab() {
        this.isUnitTab = false;
        this.isConfigurationTab = true;
        this.isCustomerTab = false;
    }

    goToSelectionTab() {
        this.isUnitTab = true;
        this.isConfigurationTab = false;
        this.isCustomerTab = false;
    }

    handleProjectOnChange(event) {
        this.selectedProject = event.target.value;
        this.selectedBuilding = null;
        this.selectedUnitModel = null;
        this.selectedUnit = [];
        this.selectedOfferType = null;
        this.selectedPriceType = null;
        this.selectedCustomerType = null;
        this.unitList = [];
        this.allUnits = [];

        this.doGetBuildingsByProjectId();
        this.doGetUnitModelsByProjectIdAndBuildingId();
        this.doGetUnits();
    }

    handleBuildingOnChange(event) {
        this.selectedBuilding = event.target.value;
        this.selectedUnitModel = null;
        this.selectedOfferType = null;
        this.selectedPriceType = null;
        if(this.selectedBuilding !== 'All') {
            this.unitList = this.allUnits.filter(unit => unit.BuildingSectionName__c === this.selectedBuilding);
        }
        console.log('Selected Project:', this.selectedProject, 'Selected Building:', this.selectedBuilding, 'Selected Type:', this.selectedDirectType);
        this.doGetUnitModelsByProjectIdAndBuildingId();
        if(this.selectedProject) {
            this.doGetUnits();
        }
    }

    handleUnitModelOnChange(event) {
        this.selectedUnitModel = event.target.value;
        this.selectedOfferType = null;
        this.selectedPriceType = null;
        if (this.selectedProject) {
            this.doGetUnits();
        }
    }

    handleCustomerTypeOnChange(event) {
        this.selectedCustomerType = event.target.value;
        this.selectedOfferType = null;
        // Clear per-unit payment plan selections when customer type changes
        this.unitList = this.unitList.map(unit => ({ ...unit, selectedPaymentPlans: [], isPreviewDisabled: true }));
        this.doGetPaymentPlans();
        this.doGetOfferTypes();
    }

    handleConfigurationComboboxFocus(event) {
        const unitId = event.currentTarget.dataset.id;
        if (unitId && unitId !== this.activeConfigurationUnitId) {
            this.activeConfigurationUnitId = unitId;
        }
    }

    handlePaymentPlanSelect(event) {
        const selectedValue = event.target.value;
        const unitId = event.target.dataset.id;
        if (!selectedValue || !unitId) return;

        this.unitList = this.unitList.map(unit => {
            if (unit.Id !== unitId) return unit;

            const alreadyAdded = unit.selectedPaymentPlans.find(p => p.value === selectedValue);
            if (alreadyAdded) {
                this.showErrorMessage('This payment plan is already added.');
                return unit;
            }

            const planLabel = this.paymentPlanList.find(p => p.value === selectedValue)?.label;
            const updatedPlans = [...unit.selectedPaymentPlans, { value: selectedValue, label: planLabel }];
            return {
                ...unit,
                selectedPaymentPlans: updatedPlans,
                isPreviewDisabled: !(unit.priceType && updatedPlans.length > 0)
            };
        });

        event.target.value = null;
    }

    handleRemovePaymentPlan(event) {
        const planId = event.detail.name;
        const unitId = event.target.dataset.unitId;
        if (!unitId) return;

        this.unitList = this.unitList.map(unit => {
            if (unit.Id !== unitId) return unit;
            const updatedPlans = unit.selectedPaymentPlans.filter(p => p.value !== planId);
            return {
                ...unit,
                selectedPaymentPlans: updatedPlans,
                isPreviewDisabled: !(unit.priceType && updatedPlans.length > 0)
            };
        });

    }

    handleDirectTypeOnChange(event) {
        this.selectedDirectType = event.target.value;

        // Direct/Indirect is selected on the first screen and controls unit results.
        // Clear offer types because their availability depends on this value.
        /*this.selectedOfferType = null;
        this.unitList = (this.unitList || []).map(unit => ({
            ...unit,
            offerType: null
        }));
        this.allUnits = (this.allUnits || []).map(unit => ({
            ...unit,
            offerType: null
        }));*/

        if (this.selectedProject) {
            this.doGetUnits();
            if (this.selectedCustomerType) this.doGetOfferTypes();
        }
    }

    handleOfferTypeOnChange(event) {
        const unitId = event.target.dataset.id;
        this.unitList = this.unitList.map(unit => unit.Id === unitId ? { ...unit, offerType: event.detail.value } : unit);
    }

    handlePriceOnChange(event) {
        const unitId = event.target.dataset.id;
        const value = event.detail.value;
        this.unitList = this.unitList.map(unit => unit.Id === unitId ? { ...unit, priceType: value, isPreviewDisabled: !(value && unit.selectedPaymentPlans.length > 0) } : unit);
    }

    handlePhoneNumberChange(event) { this.phoneNumber = event.target.value; }

    handleFirstNameChange(event) {
        this.firstName = event.target.value;
    }

    handleLastNameChange(event) {
        this.lastName = event.target.value;
    }

    handleEmailChange(event) {
        this.email = event.target.value;
    }

    handleRemarksChange(event) {
        this.remarks = event.target.value;
    }

    doGetProjects() {
        this.showLoading = true;
        getProjects({})
            .then(result => {
                this.showLoading = false;
                if (result) {
                    this.projectList = result.map(r => ({ value: r.Id, label: r.Name }));
                }
            })
            .catch(() => { this.showLoading = false; });
    }

    doGetBuildingsByProjectId() {
        this.showLoading = true;
        this.buildingList = [];
        getBuildingsByProjectId({ projectId: this.selectedProject }).then(result => {
            this.showLoading = false;
            if(result) {
                let options = [{ value: 'All', label: 'All' }];
                options = [...options, ...result.map(r => ({ value: r.Id, label: r.Name }))];
                this.buildingList = options;
            }
        }).catch(()=>{ 
            this.showLoading = false; 
        });
    }

    doGetUnitModelsByProjectIdAndBuildingId() {
        this.showLoading = true;
        this.unitModelList = [];
        let buildingId = this.selectedBuilding === 'All' ? null : this.selectedBuilding;
        getUnitModelsByProjectIdAndBuildingId({ projectId: this.selectedProject, buildingId: buildingId })
        .then(result => {
            console.log('Unit Models fetched:', result);
            this.showLoading = false;
            if (result) {
                let options = [{ value: 'All', label: 'All' }];
                options = [...options, ...result.map(r => ({ value: r, label: r }))];
                this.unitModelList = options;
            }
        }).catch(error => { 
            console.error('Error fetching unit models:', error);
            this.showLoading = false; 
        });
    }

    doGetUnits() {
        if (!this.selectedProject) return;
        this.showLoading = true;

        console.log('Building Selcted: ', this.selectedBuilding);
        let buildingId = this.selectedBuilding === 'All' ? null : this.selectedBuilding;
        getUnits({ projectId: this.selectedProject, buildingId: buildingId, unitModel: this.selectedUnitModel, directType: this.selectedDirectType })
            .then(result => {
                this.showLoading = false;
                // Merge the newly fetched filter results with previously selected units.
                // This keeps selections and per-unit configuration when filters change.
                const existingUnitsById = new Map(
                    [...(this.allUnits || []), ...(this.unitList || [])].map(unit => [unit.Id, unit])
                );

                const fetchedUnits = (result || []).map(record => {
                    // Support both direct Unit__c records and wrapper responses
                    // where the actual unit fields are nested under unitDetails.
                    const unitFields = record?.unitDetails || record;
                    const unitId = record?.Id || unitFields?.Id;
                    const existing = existingUnitsById.get(unitId);
                    return {
                        ...unitFields,
                        ...record,
                        // Flatten unit fields after the wrapper so the table can
                        // bind consistently to unit.Name, unit.UnitType__c, etc.
                        ...unitFields,
                        ...(existing || {}),
                        Id: unitId,
                        isSelected: this.selectedUnit.includes(unitId),
                        selectedPaymentPlans: existing?.selectedPaymentPlans || [],
                        priceType: existing?.priceType ?? unitFields?.priceType ?? record?.priceType,
                        offerType: existing?.offerType ?? unitFields?.offerType ?? record?.offerType,
                        isPreviewDisabled: existing
                            ? !(existing.priceType && (existing.selectedPaymentPlans || []).length > 0)
                            : true
                    };
                });

                const selectedUnitsNotInResults = [...existingUnitsById.values()]
                    .filter(unit => this.selectedUnit.includes(unit.Id) &&
                        !fetchedUnits.some(fetched => fetched.Id === unit.Id));

                this.unitList = [...selectedUnitsNotInResults, ...fetchedUnits];
                this.allUnits = [...this.unitList]; // Search source also retains selected units.
            })
            .catch(error => {
                this.showLoading = false;
                this.unitList = [];
                console.error('Error fetching units:', error);
            });
    }

    doGetPaymentPlans() {
        this.paymentPlanList = [];
        this.showLoading = true;
        getPaymentPlans({ projectId: this.selectedProject, customerType: this.selectedCustomerType })
            .then(result => {
                this.showLoading = false;
                if (result) {
                    this.paymentPlanList = result.map(r => ({ value: r.Id, label: r.Name }));
                }
            })
            .catch(() => { this.showLoading = false; });
    }

    doGetOfferTypes() {
        this.offerTypeList = [];
        this.showLoading = true;
        getOfferTypes({ projectId: this.selectedProject, customerType: this.selectedCustomerType, directType: this.selectedDirectType })
            .then(result => {
                this.showLoading = false;
                if (result) {
                    this.offerTypeList = result.map(r => ({ value: r.Id, label: r.Name }));
                }
            })
            .catch(() => { this.showLoading = false; });
    }

    getOfferPdfUrl(unitId) {
        const unit = this.unitList.find(u => u.Id === unitId);

        if (!unit) {
            this.showErrorMessage('Unit not found.');
            return null;
        }

        if (!unit.priceType || !unit.selectedPaymentPlans?.length) {
            this.showErrorMessage(
                'Select a Price Type and at least one Payment Plan before previewing this unit.'
            );
            return null;
        }

        const selectedPaymentPlans = unit.selectedPaymentPlans
            .map(plan => plan.value)
            .join('|');

        const offerTypeId = unit.offerType || '';

        return `/apex/OfferDetailsPDF?id=${unit.Id}` +
            `&currentUnit=${unit.Id}` +
            `&currentOffer=${offerTypeId}` +
            `&selectedPayments=${selectedPaymentPlans}` +
            `&finishingtypeValues=${encodeURIComponent(unit.priceType || '')}`;
    }

    handlePreviewClick(event) {
        const unitId = event.target.dataset.id || event.currentTarget.dataset.id;
        const pdfUrl = this.getOfferPdfUrl(unitId);

        if (!pdfUrl) {
            return;
        }

        this.previewUrl = `${pdfUrl}#zoom=page-width`;
        this.showPreview = true;
    }

    handleDownloadClick(event) {
        const unitId = event.target.dataset.id || event.currentTarget.dataset.id;
        const unit = this.unitList.find(u => u.Id === unitId);

        if (!unit) {
            this.showErrorMessage('Unit not found.');
            return;
        }

        if (!unit.priceType || !unit.selectedPaymentPlans?.length) {
            this.showErrorMessage(
                'Select a Price Type and at least one Payment Plan before downloading.'
            );
            return;
        }

        const selectedPaymentPlans = unit.selectedPaymentPlans
            .map(plan => plan.value)
            .join('|');
        const offerTypeId = unit.offerType || '';
        const priceType = unit.priceType || '';
        const customerName = [this.firstName, this.lastName].filter(Boolean).join(' ');

        // The Salesforce mobile app ignores blob downloads, so the PDF is saved as a temporary file and opened natively.
        if (this.isMobileDevice) {
            this.downloadOfferOnMobile({
                unitId: unit.Id,
                offerTypeId: offerTypeId,
                selectedPayments: selectedPaymentPlans,
                priceType: priceType,
                customerName: customerName,
                fileName: `Offer-${unit.Name || 'Unit'}.pdf`
            });
            return;
        }

        this.showLoading = true;
        getOfferPdfBase64({
            unitId: unit.Id,
            offerTypeId: offerTypeId,
            selectedPayments: selectedPaymentPlans,
            priceType: priceType,
            customerName: customerName
        })
            .then(base64Data => {
                this.showLoading = false;
                this.downloadPdfFile(base64Data, `Offer-${unit.Name || 'Unit'}.pdf`);
            })
            .catch(error => {
                this.showLoading = false;
                const message = error?.body?.message || error?.message || 'Failed to download PDF.';
                this.showErrorMessage(message);
            });
    }

    downloadOfferOnMobile(offerDetails) {
        this.showLoading = true;
        createTemporaryOfferPdf(offerDetails)
            .then(contentDocumentId => {
                this.showLoading = false;
                this.openPdfFile(contentDocumentId);
            })
            .catch(error => {
                this.showLoading = false;
                const message = error?.body?.message || error?.message || 'Failed to download PDF.';
                this.showErrorMessage(message);
            });
    }

    openPdfFile(contentDocumentId) {
        this[NavigationMixin.Navigate]({
            type: 'standard__namedPage',
            attributes: {
                pageName: 'filePreview'
            },
            state: {
                recordIds: contentDocumentId,
                selectedRecordId: contentDocumentId
            }
        });
    }

    downloadPdfFile(base64Data, fileName) {
        const byteCharacters = atob(base64Data);
        const byteNumbers = new Array(byteCharacters.length);
        for (let i = 0; i < byteCharacters.length; i++) {
            byteNumbers[i] = byteCharacters.charCodeAt(i);
        }
        const byteArray = new Uint8Array(byteNumbers);
        const blob = new Blob([byteArray], { type: 'application/pdf' });
        const blobUrl = URL.createObjectURL(blob);

        const link = document.createElement('a');
        link.href = blobUrl;
        link.download = fileName;
        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);
        URL.revokeObjectURL(blobUrl);
    }

    handleClosePreview() {
        this.showPreview = false;
        this.previewUrl = null;
    }

    handleHeaderClose() {
        if (this.showPreview) {
            this.handleClosePreview();
            return;
        }

        this.handleCloseModal();
    }

    handleGenerateSalesOffer() {
        if (!this.firstName || !this.lastName || !this.email) {
            this.showErrorMessage('Please enter customer details.');
            return;
        }

        const configuredUnits = this.unitList.filter(unit => this.selectedUnit.includes(unit.Id) && unit.priceType && unit.selectedPaymentPlans.length > 0);
        if (!configuredUnits.length) { this.showErrorMessage('Please configure at least one selected unit with a Price Type and Payment Plan.'); return; }
        const unitIdVspaymentPlanIdsMap = {};
        const unitIdVsOfferTypeIdMap = {};
        const unitIdVsPriceTypeMap = {};
        configuredUnits.forEach(unit => {
            unitIdVspaymentPlanIdsMap[unit.Id] = unit.selectedPaymentPlans.map(plan => plan.value);
            unitIdVsOfferTypeIdMap[unit.Id] = unit.offerType || '';
            unitIdVsPriceTypeMap[unit.Id] = unit.priceType;
        });

        const validOfferTypeMap = {};

        Object.entries(unitIdVsOfferTypeIdMap || {}).forEach(([unitId, offerTypeId]) => {
            if (offerTypeId) {
                validOfferTypeMap[unitId] = offerTypeId;
            }
        });
        const unitData = {
            unitIds: configuredUnits.map(unit => unit.Id),
            unitIdVspaymentPlanIdsMap,
            unitIdVsOfferTypeIdMap: validOfferTypeMap,
            unitIdVsPriceTypeMap
        };

        this.showLoading = true;
        console.log('Selected Unit Payload:', JSON.stringify(unitData));
        console.log('Selected Unit Payload Type:', typeof unitData);
        generateSalesOffer({    
            projectId: this.selectedProject,
            selectedUnit: JSON.stringify(unitData),
            firstName: this.firstName,
            lastName: this.lastName,
            email: this.email,
            remarks: this.remarks,
            customerType: this.selectedCustomerType
        }).then(async result => {
            this.showLoading = false;

            if (result && result.Id) {
                let url = `/lightning/r/SalesOffer__c/${result.Id}/view`;

                
                    url = await this[NavigationMixin.GenerateUrl]({
                        type: 'standard__recordPage',
                        attributes: { recordId: result.Id, actionName: 'view' }
                    });
                

                this.showSuccessMessage(`Sales Offer has been sent to ${this.email}.`);

            } else {
                this.createdSalesOffers = [];
                this.showErrorMessage('No Sales Offer record was returned.');
            }

        }).catch(error => {
            this.showLoading = false;
            let message;
            if (Array.isArray(error.body)) {
                message = error.body.map(e => e.message).join(', ');
            } else if (typeof error.body.message === 'string') {
                message = error.body.message;
            }
            this.showErrorMessage(JSON.stringify(message));
        });
    }

    showErrorMessage(msg) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Error',
                message: msg,
                variant: 'error',
                mode: 'dismissable'
            })
        );
    }

    showSuccessMessage(msg) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: msg,
                variant: 'success',
                mode: 'dismissable'
            })
        );
    }
}