import { LightningElement, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getUnassignedCases from '@salesforce/apex/EngineerAssignmentController.getUnassignedCases';
import getRecommendations from '@salesforce/apex/EngineerAssignmentController.getRecommendations';
import assignEngineer from '@salesforce/apex/EngineerAssignmentController.assignEngineer';

const SCORE = { type: 'number', typeAttributes: { maximumFractionDigits: 0 }, cellAttributes: { alignment: 'left' } };

const COLUMNS = [
    { label: 'Rank', fieldName: 'rank', type: 'number', initialWidth: 70, cellAttributes: { alignment: 'left' } },
    { label: 'Engineer', fieldName: 'engineerName' },
    { label: 'Total', fieldName: 'totalScore', type: 'number',
      typeAttributes: { minimumFractionDigits: 1, maximumFractionDigits: 1 }, cellAttributes: { alignment: 'left' } },
    { label: 'Skill', fieldName: 'skillScore', ...SCORE },
    { label: 'Avail.', fieldName: 'availabilityScore', ...SCORE },
    { label: 'Location', fieldName: 'locationScore', ...SCORE },
    { label: 'Workload', fieldName: 'workloadScore', ...SCORE },
    { type: 'button', initialWidth: 110,
      typeAttributes: { label: 'Assign', name: 'assign', variant: 'brand' } }
];

export default class EngineerAssignmentBoard extends LightningElement {
    columns = COLUMNS;
    cases = [];
    recommendations = [];
    selectedCaseId;
    error;
    isLoadingCases = true;
    isLoadingRecs = false;
    wiredCasesResult;

    @wire(getUnassignedCases)
    wiredCases(result) {
        this.wiredCasesResult = result;
        if (result.data) {
            this.cases = result.data;
            this.error = undefined;
        } else if (result.error) {
            this.error = this.reduceError(result.error);
            this.cases = [];
        }
        this.isLoadingCases = false;
    }

    get caseItems() {
        return this.cases.map((c) => ({
            ...c,
            itemClass: 'slds-var-p-around_small case-item' + (c.caseId === this.selectedCaseId ? ' selected' : '')
        }));
    }

    get caseCount() { return this.cases.length; }
    get hasCases() { return this.cases.length > 0; }
    get noCases() { return !this.isLoadingCases && this.cases.length === 0; }
    get hasRecommendations() { return this.recommendations.length > 0; }

    handleSelectCase(event) {
        this.selectedCaseId = event.currentTarget.dataset.id;
        this.isLoadingRecs = true;
        this.recommendations = [];
        getRecommendations({ caseId: this.selectedCaseId })
            .then((data) => {
                this.recommendations = data.map((r, index) => ({ ...r, rank: index + 1 }));
                this.error = undefined;
            })
            .catch((err) => this.toast('Could not score engineers', this.reduceError(err), 'error'))
            .finally(() => { this.isLoadingRecs = false; });
    }

    handleRowAction(event) {
        if (event.detail.action.name === 'assign') {
            const { engineerId, engineerName } = event.detail.row;
            this.isLoadingRecs = true;
            assignEngineer({ caseId: this.selectedCaseId, engineerId })
                .then(() => {
                    this.toast('Case assigned', `${engineerName} now owns this case`, 'success');
                    this.selectedCaseId = undefined;
                    this.recommendations = [];
                    return refreshApex(this.wiredCasesResult);
                })
                .catch((err) => this.toast('Assignment failed', this.reduceError(err), 'error'))
                .finally(() => { this.isLoadingRecs = false; });
        }
    }

    handleRefresh() {
        this.isLoadingCases = true;
        refreshApex(this.wiredCasesResult).finally(() => { this.isLoadingCases = false; });
    }

    toast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    reduceError(error) {
        if (Array.isArray(error.body)) { return error.body.map((e) => e.message).join(', '); }
        return error.body && error.body.message ? error.body.message : error.message;
    }
}
