import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import MACHINE_CODE from '@salesforce/schema/Installed_Machine__c.Machine_Code__c';

export default class MachineQrCode extends LightningElement {
    @api recordId;

    @wire(getRecord, { recordId: '$recordId', fields: [MACHINE_CODE] })
    machine;

    get machineCode() {
        return this.machine && this.machine.data ? getFieldValue(this.machine.data, MACHINE_CODE) : undefined;
    }

    get hasCode() { return !!this.machineCode; }

    get altText() { return `QR code for machine ${this.machineCode}`; }

    get qrUrl() {
        return `https://api.qrserver.com/v1/create-qr-code/?size=220x220&margin=8&data=${encodeURIComponent(this.machineCode)}`;
    }
}
