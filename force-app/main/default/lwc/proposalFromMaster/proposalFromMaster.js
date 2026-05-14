import { LightningElement, api, track } from 'lwc';
import getDecodedId from '@salesforce/apex/ColinaUtilityClass.getDecodedId';
import getProposalDetails from '@salesforce/apex/ProposalFormController.getProposalDetails';

const CARRIER_COMPONENT_MAP = {
    'cg atlantic general': 'contractor', 
    'indigo': 'testinfo'
};

export default class ProposalFromMaster extends LightningElement {
    @api recordId;
    @api encodedId;
    @track isPublicSite = false;   // ← @track so HTML re-renders when it changes
    @track questions = [];
   @track selectedComponent = null;
   @track isCarrierNotAvailable = false;

  
    decideComponent(carrier) {
    const key = (carrier || '').toLowerCase().trim();

    this.selectedComponent = CARRIER_COMPONENT_MAP[key] || null;

    }

    connectedCallback() {
        this.initializeRecord();
        this.getCarrierInfo();
    }

    initializeRecord() {
        // Public site — encodedId present, no recordId
        if (!this.recordId && this.encodedId) {
            this.isPublicSite = true;           // ← mark as public site
            getDecodedId({ encodedId: this.encodedId })
                .then(result => {
                    this.recordId = result;
                   this.getCarrierInfo();
                })
                .catch(error => {
                    console.error('Decode error:', error);
                });
        }
        // CRM record page
        else if (this.recordId) {
            this.isPublicSite = false;          // ← explicitly false in CRM
           // this.GetProposal();
           this.getCarrierInfo();
        }
        else {
            console.error('No recordId or encodedId available');
        }
    }

     getCarrierInfo(){
        getProposalDetails({ recordId: this.recordId })
            .then(result => {
                this.carrier = result?.carrier;
                this.lob = result?.lob;

                this.setComponent(this.carrier);

            })
            .catch(error => {
                console.error('Error fetching proposal:', error);
            });

      }

        setComponent(carrier) {
        const key = (carrier || '').toLowerCase().trim();
        this.selectedComponent = CARRIER_COMPONENT_MAP[key] || null;
             const allowedCarriers = new Set([
        'cg atlantic general',
        'indigo'
    ]);

    const isAllowed = allowedCarriers.has(key);

    this.isCarrierNotAvailable = !isAllowed;

    if (!isAllowed) {
        this.selectedComponent = null;
    }

      }

        get isContractor() {
        return this.selectedComponent === 'contractor';
     }

        get isTestInfo() {
       return this.selectedComponent === 'testinfo';
     }

     get isProductNotAvailable() {
    return this.selectedComponent 
        && !this.isContractor 
        && !this.isTestInfo;
}

    handleChildData(event) {
        const data = event.detail;
        this.hasNoQuestionsParent = data.hasNoQuestions;
        this.lob = data.lob;
    }

    handlePrintClick() {
        let printableElement = this.template.querySelector('.print-section');
        if (printableElement) {
            let clone = printableElement.cloneNode(true);
            let printWindow = window.open('', '_blank');
            if (printWindow) {
                printWindow.document.body.appendChild(clone);
                let style = printWindow.document.createElement('style');
                style.textContent = `
                    @page {
                        size: auto;
                        margin: 0mm;
                    }
                    @media print {
                        body {
                            margin: 0;
                            padding: 0;
                        }
                        .no-print {
                            display: none;
                        }
                    }
                `;
                printWindow.document.head.appendChild(style);
                printWindow.focus();
                printWindow.print();
                printWindow.close();
            } else {
                console.error('Failed to open print window');
            }
        } else {
            console.error('Printable element not found');
        }
    }
}