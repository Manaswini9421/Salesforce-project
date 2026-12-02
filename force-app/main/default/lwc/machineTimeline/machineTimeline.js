import { LightningElement, api, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import getTimeline from '@salesforce/apex/MachineTimelineController.getTimeline';

export default class MachineTimeline extends LightningElement {
    @api recordId; // filled automatically on a record page

    events = [];
    error;
    isLoading = true;
    wiredResult;

    @wire(getTimeline, { machineId: '$recordId' })
    wiredTimeline(result) {
        this.wiredResult = result;
        const { data, error } = result;
        if (data) {
            const now = new Date();
            this.events = data.map((e, index) => ({
                ...e,
                key: `${index}-${e.category}`,
                upcoming: new Date(e.eventDate) > now
            }));
            this.error = undefined;
        } else if (error) {
            this.error = error.body ? error.body.message : error.message;
            this.events = [];
        }
        this.isLoading = false;
    }

    get hasEvents() {
        return this.events.length > 0;
    }

    get noEvents() {
        return !this.isLoading && !this.error && this.events.length === 0;
    }

    handleRefresh() {
        this.isLoading = true;
        refreshApex(this.wiredResult).finally(() => {
            this.isLoading = false;
        });
    }
}
