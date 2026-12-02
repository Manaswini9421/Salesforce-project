import { LightningElement, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getParts from '@salesforce/apex/SparePartsController.getParts';
import restockPart from '@salesforce/apex/SparePartsController.restockPart';

const LEFT = { alignment: 'left' };

const COLUMNS = [
    { label: 'Code', fieldName: 'Part_Code__c' },
    { label: 'Part', fieldName: 'Name' },
    { label: 'In stock', fieldName: 'Available_Quantity__c', type: 'number', cellAttributes: LEFT },
    { label: 'Reorder level', fieldName: 'Reorder_Level__c', type: 'number', cellAttributes: LEFT },
    { label: 'Unit cost', fieldName: 'Unit_Cost__c', type: 'currency',
      typeAttributes: { currencyCode: 'INR' }, cellAttributes: LEFT },
    { label: 'Status', fieldName: 'status', cellAttributes: { class: { fieldName: 'statusClass' } } },
    { type: 'button', initialWidth: 110,
      typeAttributes: { label: 'Restock', name: 'restock', variant: 'neutral' } }
];

export default class SparePartsInventory extends LightningElement {
    columns = COLUMNS;
    rows = [];
    lowOnly = false;
    selectedPart;
    quantity = 10;
    error;
    isLoading = true;
    wiredResult;

    @wire(getParts)
    wiredParts(result) {
        this.wiredResult = result;
        if (result.data) {
            this.rows = result.data.map((p) => {
                const low = p.Available_Quantity__c <= p.Reorder_Level__c;
                return {
                    ...p,
                    isLow: low,
                    status: low ? 'LOW STOCK' : 'OK',
                    statusClass: low ? 'slds-text-color_error slds-text-title_caps' : 'slds-text-color_success'
                };
            });
            this.error = undefined;
        } else if (result.error) {
            this.error = this.reduceError(result.error);
            this.rows = [];
        }
        this.isLoading = false;
    }

    get visibleRows() { return this.lowOnly ? this.rows.filter((r) => r.isLow) : this.rows; }
    get totalCount() { return this.rows.length; }
    get lowCount() { return this.rows.filter((r) => r.isLow).length; }

    handleToggle(event) { this.lowOnly = event.target.checked; }

    handleRowAction(event) {
        if (event.detail.action.name === 'restock') {
            this.selectedPart = event.detail.row;
            this.quantity = 10;
        }
    }

    handleQuantityChange(event) { this.quantity = event.target.value; }

    handleCancel() { this.selectedPart = undefined; }

    handleRestock() {
        const qty = parseInt(this.quantity, 10);
        if (!qty || qty <= 0) {
            this.toast('Check the quantity', 'Enter a whole number greater than zero.', 'warning');
            return;
        }
        this.isLoading = true;
        restockPart({ partId: this.selectedPart.Id, quantity: qty })
            .then(() => {
                this.toast('Stock added', `${qty} units added to ${this.selectedPart.Name}`, 'success');
                this.selectedPart = undefined;
                return refreshApex(this.wiredResult);
            })
            .catch((err) => this.toast('Restock failed', this.reduceError(err), 'error'))
            .finally(() => { this.isLoading = false; });
    }

    toast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    reduceError(error) {
        if (Array.isArray(error.body)) { return error.body.map((e) => e.message).join(', '); }
        return error.body && error.body.message ? error.body.message : error.message;
    }
}
