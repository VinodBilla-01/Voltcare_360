import { LightningElement, wire, track } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getWorkloadBoardData from '@salesforce/apex/TechnicianWorkloadController.getWorkloadBoardData';
import reassignVisit from '@salesforce/apex/TechnicianWorkloadController.reassignVisit';

export default class TechnicianWorkloadBoard extends LightningElement {
    @track allTechnicians = [];
    @track unassignedVisits = [];
    @track centerOptions = [];
    @track skillOptions = [];

    totalOpenVisitsCount = 0;
    availableTechniciansCount = 0;

    searchTerm = '';
    selectedCenter = 'ALL';
    selectedSkill = 'ALL';
    selectedStatus = 'ALL';

    selectedReassignMap = {};
    isLoading = true;
    errorMessage;
    wiredBoardResult;

    @wire(getWorkloadBoardData)
    wiredBoard(result) {
        this.wiredBoardResult = result;
        const { data, error } = result;
        this.isLoading = false;

        if (data) {
            this.errorMessage = undefined;
            this.allTechnicians = (data.technicians || []).map((t) => ({
                ...t,
                hasOpenVisits: t.openVisits && t.openVisits.length > 0,
                statusBadgeClass: t.isAvailable ? 'badge badge-success' : 'badge badge-muted'
            }));
            this.unassignedVisits = data.unassignedVisits || [];
            this.centerOptions = data.serviceCenterOptions || [];
            this.skillOptions = data.skillOptions || [];
            this.totalOpenVisitsCount = data.totalOpenVisits || 0;
            this.availableTechniciansCount = data.availableTechnicians || 0;
        } else if (error) {
            this.errorMessage = this.extractErrorMessage(error);
            this.allTechnicians = [];
            this.unassignedVisits = [];
        }
    }

    get totalTechniciansCount() {
        return this.allTechnicians.length;
    }

    get unassignedVisitsCount() {
        return this.unassignedVisits.length;
    }

    get hasUnassignedVisits() {
        return this.unassignedVisits.length > 0;
    }

    get centerFilterOptions() {
        return [{ label: 'All Service Centers', value: 'ALL' }, ...this.centerOptions];
    }

    get skillFilterOptions() {
        const dynamicSkills = this.skillOptions.map((s) => ({ label: s, value: s }));
        return [{ label: 'All Skills', value: 'ALL' }, ...dynamicSkills];
    }

    get statusFilterOptions() {
        return [
            { label: 'All Statuses', value: 'ALL' },
            { label: 'Available Only', value: 'Available' },
            { label: 'Busy / Unavailable', value: 'Unavailable' }
        ];
    }

    get technicianDropdownOptions() {
        return this.allTechnicians.map((t) => ({
            label: `${t.name} (${t.status} • ${t.openVisitCount} open)`,
            value: t.id
        }));
    }

    get filteredTechnicians() {
        const term = (this.searchTerm || '').toLowerCase().trim();
        return this.allTechnicians.filter((tech) => {
            const matchesSearch =
                !term ||
                (tech.name && tech.name.toLowerCase().includes(term)) ||
                (tech.employeeId && tech.employeeId.toLowerCase().includes(term));

            const matchesCenter =
                this.selectedCenter === 'ALL' || tech.serviceCenterId === this.selectedCenter;

            const matchesSkill =
                this.selectedSkill === 'ALL' ||
                (tech.skillList && tech.skillList.includes(this.selectedSkill));

            const matchesStatus =
                this.selectedStatus === 'ALL' ||
                (this.selectedStatus === 'Available' && tech.isAvailable) ||
                (this.selectedStatus === 'Unavailable' && !tech.isAvailable);

            return matchesSearch && matchesCenter && matchesSkill && matchesStatus;
        });
    }

    get hasFilteredTechnicians() {
        return this.filteredTechnicians.length > 0;
    }

    handleSearchChange(event) {
        this.searchTerm = event.target.value;
    }

    handleCenterChange(event) {
        this.selectedCenter = event.detail.value;
    }

    handleSkillChange(event) {
        this.selectedSkill = event.detail.value;
    }

    handleStatusChange(event) {
        this.selectedStatus = event.detail.value;
    }

    handleClearFilters() {
        this.searchTerm = '';
        this.selectedCenter = 'ALL';
        this.selectedSkill = 'ALL';
        this.selectedStatus = 'ALL';
    }

    handleTechSelection(event) {
        const visitId = event.target.dataset.visitId;
        const techId = event.detail.value;
        this.selectedReassignMap = {
            ...this.selectedReassignMap,
            [visitId]: techId
        };
    }

    async handleReassignClick(event) {
        const visitId = event.target.dataset.visitId;
        const targetTechId = this.selectedReassignMap[visitId];

        if (!targetTechId) {
            this.showToast('Selection Required', 'Please choose a target technician first.', 'warning');
            return;
        }

        this.isLoading = true;
        try {
            await reassignVisit({ visitId, newTechnicianId: targetTechId });
            this.showToast('Visit Assigned', 'Service visit technician updated successfully.', 'success');
            await refreshApex(this.wiredBoardResult);
        } catch (error) {
            this.showToast('Reassignment Failed', this.extractErrorMessage(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    async handleRefresh() {
        this.isLoading = true;
        try {
            await refreshApex(this.wiredBoardResult);
        } finally {
            this.isLoading = false;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    extractErrorMessage(error) {
        if (!error) return 'An unexpected error occurred.';
        if (Array.isArray(error.body)) {
            return error.body.map((e) => e.message).join(', ');
        }
        if (error.body && typeof error.body.message === 'string') {
            return error.body.message;
        }
        return error.message || 'Unknown error loading workload board.';
    }
}