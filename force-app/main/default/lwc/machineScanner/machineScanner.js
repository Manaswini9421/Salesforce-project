import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getBarcodeScanner } from 'lightning/mobileCapabilities';
import findByCode from '@salesforce/apex/MachineLookupController.findByCode';

export default class MachineScanner extends NavigationMixin(LightningElement) {
    // Design-time property the utility bar target requires; unused on an App Page.
    @api label;

    code = '';
    isLoading = false;
    scanner;
    scannerAvailable = false;

    connectedCallback() {
        this.scanner = getBarcodeScanner();
        this.scannerAvailable = !!this.scanner && this.scanner.isAvailable();
    }

    get scannerUnavailable() { return !this.scannerAvailable; }

    handleCodeChange(event) { this.code = event.target.value; }

    handleKeyUp(event) {
        if (event.key === 'Enter') { this.handleLookup(); }
    }

    handleScan() {
        const options = {
            barcodeTypes: [this.scanner.barcodeTypes.QR],
            instructionText: 'Point the camera at the machine QR code',
            successText: 'Machine code scanned'
        };
        this.scanner
            .beginCapture(options)
            .then((results) => {
                if (results && results.length > 0) {
                    this.code = results[0].value;
                    return this.lookup();
                }
                return undefined;
            })
            .catch((error) => {
                if (error.code !== 'USER_DISMISSED') {
                    this.toast('Scan failed', error.message, 'error');
                }
            })
            .finally(() => this.scanner.endCapture());
    }

    handleLookup() {
        this.lookup().catch(() => {});
    }

    lookup() {
        this.isLoading = true;
        return findByCode({ machineCode: this.code })
            .then((machineId) => {
                this[NavigationMixin.Navigate]({
                    type: 'standard__recordPage',
                    attributes: { recordId: machineId, objectApiName: 'Installed_Machine__c', actionName: 'view' }
                });
            })
            .catch((error) => {
                const message = error.body && error.body.message ? error.body.message : error.message;
                this.toast('Machine not found', message, 'error');
                throw error;
            })
            .finally(() => { this.isLoading = false; });
    }

    toast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
