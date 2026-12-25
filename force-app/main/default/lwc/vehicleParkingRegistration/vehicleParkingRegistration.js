import { LightningElement, api, wire} from 'lwc';
import getUnitDetails from '@salesforce/apex/CommunitySiteController.getUnitNVehicleParkingsByUnitIds';
import createVehicleDetails from '@salesforce/apex/CommunitySiteController.createVehicleDetails';
import getUnitsForCustomer from '@salesforce/apex/CommunitySiteController.getUnitsForCustomer';
import hasActiveVehicleRequest from '@salesforce/apex/CommunitySiteController.hasActiveVehicleRequest';
import { CurrentPageReference } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getCountryRegionValues from '@salesforce/apex/CommunitySiteController.getCountryRegionValues';
const ACCEPTED_FILE_FORMATS = ['.pdf','.jpeg'];
const TAWTHEEQ_EJARI_DOC = 'Tawtheeq /Ejari Document';
const TITLE_DEED_DOC = 'Title Deed Document';
const MULKIYA_DOC = 'Mulkiya Document';
const EMIRATES_ID_DOC = 'Emirates Id';


export default class VehicleParkingRegistration extends LightningElement {
    unitName;
    customerName;
    buildingName;
    numberOfCarParks;
    vehicleRows = [];
    draftValues = [];
    unitOptions = []; 
    countryOptions = [];
    unitFound = false;
    error;
    unitId;
    vehicleParkingRecId;
    customerId;
    selectedUnitId;
    showSuccess = false;
    showLoading = false;
    projectId;
    projectName;
    isTenant = false;
    isOwner = false;
    tawtheeqStartDate;
    tawtheeqEndDate;
    uploadedFiles = {};
    tenantFileName = 'Upload Tawtheeq / Ejari Document';
    ownerFileName = 'Upload Title Deed Document';
    mulkiyaFileName = 'Upload Mulkiya Document (Front and Back)';
    emiratesIdFileName = 'Upload Emirates ID (Front and Back)';
    dateError = false;
    showInProgressMessage = false;
    
    @wire(getCountryRegionValues)
    wiredCountryRegionValues({ data, error }) {
        if (data) {
            
            this.countryOptions = data.map(value => ({
                label: value,
                value: value
            }));
        } else if (error) {
            console.error(
                'Country Region Apex Error:',
                JSON.stringify(error)
            );
            this.countryOptions = [];
        }
      
    }
    // Required documents: Tawtheeq/Ejari (tenant) or Title Deed (owner), plus Mulkiya Document and Emirates Id (front and back) for both
    get requiredDocuments() {
        const primaryDoc = this.isTenant
            ? { docName: TAWTHEEQ_EJARI_DOC, label: this.tenantFileName }
            : { docName: TITLE_DEED_DOC, label: this.ownerFileName };
        // Primary doc is kept last so the Tawtheeq upload sits right above the Tawtheeq contract dates
        return [
            { docName: MULKIYA_DOC, label: this.mulkiyaFileName },
            { docName: EMIRATES_ID_DOC, label: this.emiratesIdFileName },
            primaryDoc
        ].map(doc => ({
            ...doc,
            fileName: this.uploadedFiles[doc.docName]?.filename || ''
        }));
    }
    get isSaveDisabled() { 
        

        const allVehiclesFilled = this.vehicleRows.every(v => v.VehicleMakeModel && v.VehiclePlateNumber && v.CountryRegion &&  v.Category !== null && v.Category !== undefined && v.Category !== '' && v.EffectiveStartDate && v.EffectiveEndDate );
        // Validate Start Date must be earlier than End Date
        const allVehicleDatesValid = this.vehicleRows.every(row => {
            if (!row.EffectiveStartDate || !row.EffectiveEndDate) {
                return false;
            }

            return new Date(row.EffectiveStartDate) < new Date(row.EffectiveEndDate);
        });
        const hasFile = this.requiredDocuments.every(doc => this.uploadedFiles[doc.docName]?.base64);
        const tenantDateValid = !this.isTenant || (this.tawtheeqStartDate && this.tawtheeqEndDate && !this.dateError);
        return !(allVehiclesFilled && allVehicleDatesValid && hasFile && tenantDateValid);
    }

    get acceptedFormats() {
        return ACCEPTED_FILE_FORMATS;
    }

    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference) {
            this.customerId = currentPageReference.state?.id;
            this.fetchUnits();
        }
    }

    // Fetch units for customer
    fetchUnits() {
        getUnitsForCustomer({ customerId: this.customerId })
            .then(data => {
                this.unitOptions = data.map(unitAllocation => ({
                    label: unitAllocation.Unit__r.Name,
                    value: unitAllocation.Unit__c
                }));

                if (data.length > 0) {
                    this.customerName = data[0].Account__r.Name;
                }

                if (this.unitOptions.length === 1) {
                    this.selectedUnitId = this.unitOptions[0].value;
                    this.handleUnitChange({ detail: { value: this.selectedUnitId } });
                }
            })
            .catch(error => {
                this.error = 'Failed to load units.';
            });
    }

    // Handle unit selection from picklist
    handleUnitChange(event) {
        this.showSuccess = false;
        this.resetUnitDetails();
        this.selectedUnitId = event.detail.value;
        if (!this.selectedUnitId) {
            return;
        }

        hasActiveVehicleRequest({accountId: this.customerId,unitId: this.selectedUnitId})
        .then(result => {
            if(result){
                this.unitFound = false;
                this.showInProgressMessage = true;
            } else {
                this.showInProgressMessage = false;
                this.loadUnitDetails(this.selectedUnitId);
            }
        })
    }
    resetUnitDetails(){
        this.tawtheeqStartDate = null;
        this.tawtheeqEndDate = null;
        this.uploadedFiles = {};
        this.vehicleRows = [];
    }

    handleFileUpload(event) {
        const file = event.target.files?.[0];
        const docName = event.target.dataset.docName;
        if(!file || !docName){
            return;
        }
        const reader = new FileReader();
        reader.onload = () => {
            this.uploadedFiles = {
                ...this.uploadedFiles,
                [docName]: {
                    docName: docName,
                    filename: file.name,
                    base64: reader.result.split(',')[1],
                    type: file.type
                }
            };
        };
        reader.readAsDataURL(file);
    }


    handleRemoveFile(event) {
        const docName = event.currentTarget.dataset.docName;
        const updatedFiles = { ...this.uploadedFiles };
        delete updatedFiles[docName];
        this.uploadedFiles = updatedFiles;
    }

    // Load unit detail and vehicle parking data
    loadUnitDetails(unitId) {
        getUnitDetails({ unitId })
            .then(unit => {
                this.isTenant = unit.ActiveTenant__c == this.customerId;
                this.isOwner = unit.Active_Sales_Order__r?.Account__c == this.customerId || false;
                this.unitName = unit.Name;
                this.unitId = unit.Id;
                this.projectId = unit.Project__c;
                this.projectName = unit.Project__r.Name;
                this.buildingName = unit.Building__r?.Name || '';
                this.vehicleRows = Array.from({ length: unit.NumberOfCarParks__c || 0 }, (_, index) => ({
                    id: index + 1,
                    VehicleMakeModel: '',
                    VehiclePlateNumber: '',
                    CountryRegion: '',
                    Category:'',
                    EffectiveStartDate: '',
                    EffectiveEndDate: ''
                })
            
                );
                this.unitFound = true;
            })
            .catch(error => {
                console.error('Error loading unit details:', error);          
                this.unitFound = false;
            });
    }

   


    handleInputChange(event) {
            const index = event.target.dataset.index;
            const field = event.target.name;

  

            // const value = event.detail?.value ?? event.target.value;
            let value = event.detail?.value ?? event.target.value;
               
            if (field === 'VehiclePlateNumber') {
                value = value.replace(/\D/g, '').slice(0, 18);;
                event.target.value = value;
            }
            if (field === 'Category') {
                value = value.replace(/\D/g, '').slice(0, 2);
                event.target.value = value;
            }
            const updatedRows = [...this.vehicleRows];

            updatedRows[index] = {
                ...updatedRows[index],
                [field]: value
            };

             // Validate only when End Date is entered
             // Validate Start Date and End Date
            if ( field === 'EffectiveStartDate' || field === 'EffectiveEndDate') {
                const startDate = updatedRows[index].EffectiveStartDate;
                const endDate = updatedRows[index].EffectiveEndDate;

                if (startDate && endDate && new Date(startDate) >= new Date(endDate)) {
                    let message= 'Start Date must be earlier than End Date.';
                    //this.showErrorMessage(message);
                    event.target.setCustomValidity(
                        'Start Date must be earlier than End Date.'
                    );
                } else {
                    event.target.setCustomValidity('');
                }

                event.target.reportValidity();
            }
        

            this.vehicleRows = updatedRows;

        }

    handleTawtheeqDateChange(event) {
        if (event.target.name === 'tawtheeqStartDate') {
            this.tawtheeqStartDate = event.target.value;
        }
        if (event.target.name === 'tawtheeqEndDate') {
            this.tawtheeqEndDate = event.target.value;
        }

        if(this.tawtheeqStartDate && this.tawtheeqEndDate){
            if(new Date(this.tawtheeqStartDate) >= new Date(this.tawtheeqEndDate)){
                this.dateError = true;
            }
            else{
                this.dateError = false;
            }
        }
    }

    handleSave() {
        this.showLoading = true;
        const payload = [];
        for (const row of this.vehicleRows) {
            const hasData = row.VehicleMakeModel?.trim() || row.VehiclePlateNumber?.trim();
            if (hasData) {
                 payload.push({
                    Unit__c: this.selectedUnitId,
                    VehicleMakeModel__c: row.VehicleMakeModel,
                    VehiclePlateNumber__c: row.VehiclePlateNumber,
                    CountryRegion__c: row.CountryRegion,
                    Category__c: row.Category,
                    EffectiveStartDate__c: row.EffectiveStartDate,
                    EffectiveEndDate__c: row.EffectiveEndDate
                });
            }
        }

        if (payload.length > 0) {
            const allDetails = {
                vehicles: payload,
                accId: this.customerId,
                accName: this.customerName,
                projectId: this.projectId,
                unitNumber: this.unitName,
                unitId: this.selectedUnitId,
                isTenant: this.isTenant,
                isOwner: this.isOwner,
                tawtheeqStartDate: this.tawtheeqStartDate,
                tawtheeqEndDate: this.tawtheeqEndDate,
                files: this.requiredDocuments
                    .map(doc => this.uploadedFiles[doc.docName])
                    .filter(file => file)
            };
             createVehicleDetails({ allDetails: JSON.stringify(allDetails) })
                .then(() => {
                    this.showLoading = false;
                    this.showSuccessMessage('Vehicle parking records saved successfully!');
                    this.showSuccess = true;
                    this.unitFound = false;
                    this.selectedUnitId = null;
                    this.resetUnitDetails();
                })
                .catch(error => {
                    this.showLoading = false;
                    let message = error?.body?.message || error?.body?.pageErrors?.[0]?.message || 'An unknown error occurred';
                    this.showErrorMessage(message);
                });
        } else {
            this.showLoading = false;
            console.log('No changes to save.');
        }
    }

    handleCancel() {
        this.unitFound = false;
        this.selectedUnitId = null;
    }

    showErrorMessage(msg) {
        const event = new ShowToastEvent({
            title: 'Error',
            message: msg,
            variant: 'error',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }

    showSuccessMessage(msg) {
        const event = new ShowToastEvent({
            title: 'Success',
            message: msg,
            variant: 'success',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }
}