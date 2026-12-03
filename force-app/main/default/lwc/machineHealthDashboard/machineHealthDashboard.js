import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';
import canSimulate from '@salesforce/customPermission/Simulate_IoT_Readings';
import getHealth from '@salesforce/apex/MachineHealthController.getHealth';
import simulateReading from '@salesforce/apex/MachineHealthController.simulateReading';

export default class MachineHealthDashboard extends LightningElement {
    @api recordId;

    // Authorisation is checked twice on purpose: here, so the buttons never render for
    // someone who cannot use them, and again in Apex, where the insert runs `as user`.
    // Hiding a control is courtesy; the Apex check is the actual security boundary.
    hasSimulatePermission = canSimulate;

    health;
    error;
    isLoading = true;
    wiredResult;

    @wire(getHealth, { machineId: '$recordId' })
    wiredHealth(result) {
        this.wiredResult = result;
        const { data, error } = result;
        if (data) {
            this.health = data;
            this.error = undefined;
        } else if (error) {
            this.error = this.reduceError(error);
            this.health = undefined;
        }
        this.isLoading = false;
    }

    get score() {
        return this.health && this.health.healthScore != null ? this.health.healthScore : 0;
    }

    get scoreLabel() {
        return this.health && this.health.healthScore != null ? String(this.health.healthScore) : 'n/a';
    }

    get ringVariant() {
        if (!this.health) { return 'base'; }
        if (this.health.healthStatus === 'Critical') { return 'expired'; }
        if (this.health.healthStatus === 'Warning') { return 'warning'; }
        return 'base-autofill';
    }

    get statusBadgeClass() {
        const status = this.health ? this.health.healthStatus : '';
        if (status === 'Critical') { return 'slds-badge slds-theme_error'; }
        if (status === 'Warning') { return 'slds-badge slds-theme_warning'; }
        return 'slds-badge slds-theme_success';
    }

    handleSimulate(event) {
        const scenario = event.target.dataset.scenario;
        this.isLoading = true;
        simulateReading({ machineId: this.recordId, scenario })
            .then(() => refreshApex(this.wiredResult))
            .then(() => notifyRecordUpdateAvailable([{ recordId: this.recordId }]))
            .then(() => this.toast('Reading logged', `${scenario} reading simulated`, 'success'))
            .catch((err) => this.toast('Could not simulate reading', this.reduceError(err), 'error'))
            .finally(() => {
                this.isLoading = false;
            });
    }

    toast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    reduceError(error) {
        if (Array.isArray(error.body)) { return error.body.map((e) => e.message).join(', '); }
        return error.body && error.body.message ? error.body.message : error.message;
    }
}
