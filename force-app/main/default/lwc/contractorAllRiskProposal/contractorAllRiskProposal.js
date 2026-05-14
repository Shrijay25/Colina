import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent }           from 'lightning/platformShowToastEvent';
import { loadScript }               from 'lightning/platformResourceLoader';
import { getRecord, getRecordNotifyChange } from 'lightning/uiRecordApi';
import CGI_LOGO                     from '@salesforce/resourceUrl/CGI_logo';
import ColinaLogo                   from '@salesforce/resourceUrl/ColinaLogo';
import HTML2CANVAS                  from '@salesforce/resourceUrl/htmlCanvas2';
import getQuestions       from '@salesforce/apex/ContractorAllRiskProposalController.getQuestions';
import getResponses       from '@salesforce/apex/ContractorAllRiskProposalController.getResponses';
import saveResponses      from '@salesforce/apex/ContractorAllRiskProposalController.saveResponses';
import attachPdfToRecord  from '@salesforce/apex/ContractorAllRiskProposalController.attachPdfToRecord';
import getSignatureBase64 from '@salesforce/apex/ContractorAllRiskProposalController.getSignatureBase64';
import isCurrentUser from '@salesforce/apex/ColinaUtilityClass.isCurrentUser';

import CIFormP1label      from '@salesforce/label/c.CIFormP1label';
import CARFormP2Label     from '@salesforce/label/c.CARFormP2Label';
import CARFormP3Label     from '@salesforce/label/c.CARFormP3Label';
import CAIFormP3label2    from '@salesforce/label/c.CAIFormP3label2';
import CAIFormP3label3    from '@salesforce/label/c.CAIFormP3label3';
import CARFormP3Label4    from '@salesforce/label/c.CARFormP3Label4';
import CARFormP3Label5    from '@salesforce/label/c.CARFormP3Label5';
import CARFormP3Label6    from '@salesforce/label/c.CARFormP3Label6';
import CARDeclaration     from '@salesforce/label/c.CARDeclaration';
import DeclarationLabel2  from '@salesforce/label/c.DeclarationLabel2';

const A4_WIDTH_PT  = 595.28;
const A4_HEIGHT_PT = 841.89;


const PROPOSAL_FIELDS = [
    'INSA__Proposal__c.INSA__Proposal_Status__c',
    'INSA__Proposal__c.Carrier_Name__c',
    'INSA__Proposal__c.INSA__Product_Type__c',
];

const DATA_TYPE_MAP = Object.freeze({
    'Text'     : { renderAs: 'text',      inputType: 'text'   },
    'Number'   : { renderAs: 'text',      inputType: 'number' },
    'Date'     : { renderAs: 'text',      inputType: 'date'   },
    'Email'    : { renderAs: 'text',      inputType: 'email'  },
    'Phone'    : { renderAs: 'text',      inputType: 'tel'    },
    'TextArea' : { renderAs: 'textarea',  inputType: null     },
    'Checkbox' : { renderAs: 'checkbox',  inputType: null     },
    'Boolean'  : { renderAs: 'checkbox',  inputType: null     },
    'Picklist' : { renderAs: 'picklist',  inputType: null     },
    'Combobox' : { renderAs: 'picklist',  inputType: null     },
    'Signature': { renderAs: 'signature', inputType: null     },
});

const DEFAULT_RENDER = Object.freeze({ renderAs: 'text', inputType: 'text' });

const SECTION_MAP = Object.freeze({
    1   : { part: 'PART 1', label: 'DETAILS OF THE PROPOSER (Contractor)'  },
    52  : { part: 'PART 2', label: 'DETAILS OF THE CONTRACT TO BE INSURED' },
    65  : { part: 'PART 3', label: 'DETAILS OF THE INSURANCE REQUIRED'     },
    100 : { part: 'PART 4', label: 'CONTRACT SITE DETAILS'                 },
    112 : { part: 'PART 5', label: 'DECLARATION'                           },
});

const ALL_TABLES = Object.freeze([
    {
        key             : 'contracts',
        triggerAfterSeq : 12,
        rows            : 4,
        columns         : [
            { header: 'Name of Principal', sequences: [13, 14, 15, 16] },
            { header: 'Nature of Work',    sequences: [17, 18, 19, 20] },
            { header: 'Completion Date',   sequences: [21, 22, 23, 24] },
            { header: 'Contract Price',    sequences: [25, 26, 27, 28] },
            { header: 'Location',          sequences: [29, 30, 31, 32] },
        ],
    },
    {
        key             : 'claims',
        triggerAfterSeq : 36,
        rows            : 4,
        columns         : [
            { header: 'Date',            sequences: [37, 38, 39, 40], isCurrency: false },
            { header: 'Nature of Claim', sequences: [41, 42, 43, 44], isCurrency: false },
            { header: 'Amount',          sequences: [45, 46, 47, 48], isCurrency: true  },
        ],
    },
    {
        key             : 'vehicles',
        triggerAfterSeq : 67,
        rows            : 3,
        columns         : [
            { header: 'Make',                        sequences: [68, 69, 70] },
            { header: 'Vehicle Model/Type/Use',      sequences: [71, 72, 73] },
            { header: 'Vehicle Age',                 sequences: [74, 75, 76] },
            { header: 'Vehicle Capacity',            sequences: [77, 78, 79] },
            { header: 'Vehicle Registration/Serial', sequences: [80, 81, 82] },
            { header: 'Vehicle Insured Value',       sequences: [83, 84, 85] },
        ],
    },
    {
        key             : 'vtwo',
        triggerAfterSeq : 90,
        rows            : 3,
        columns         : [
            { header: 'Description',   sequences: [91, 92, 93], isCurrency: false },
            { header: 'Serial Number', sequences: [94, 95, 96], isCurrency: false },
            { header: 'Insured Value', sequences: [97, 98, 99], isCurrency: true  },
        ],
    },
]);

const TRIGGER_SEQ_MAP = new Map(ALL_TABLES.map(t => [t.triggerAfterSeq, t]));

const ALL_TABLE_SEQ_SET = new Set(
    ALL_TABLES.flatMap(t => t.columns.flatMap(col => col.sequences))
);

function enrichQuestion(q) {
    const render = DATA_TYPE_MAP[(q.Data_Type__c || '').trim()] || DEFAULT_RENDER;

    const picklistOptions = (q.Picklist_Values__c || '')
        .split(',').map(v => v.trim()).filter(Boolean)
        .map(v => ({ label: v, value: v }));

    const section    = SECTION_MAP[q.Question_Sequence__c] || null;
    const hasSection = section !== null;

    const tableTriggerConfig = TRIGGER_SEQ_MAP.get(q.Question_Sequence__c) || null;
    const isTableQuestion    = ALL_TABLE_SEQ_SET.has(q.Question_Sequence__c);
    const isSignatureType    = render.renderAs === 'signature';
    const isNormalQuestion   = !tableTriggerConfig && !isTableQuestion && !isSignatureType;

    return {
        ...q,
        sequenceBadge      : `Seq: ${q.Question_Sequence__c}`,
        isTextType         : render.renderAs === 'text',
        isTextAreaType     : render.renderAs === 'textarea',
        isCheckboxType     : render.renderAs === 'checkbox',
        isPicklistType     : render.renderAs === 'picklist',
        inputType          : render.inputType,
        picklistOptions,
        hasSection,
        sectionPart        : hasSection ? section.part  : '',
        sectionLabel       : hasSection ? section.label : '',
        isPart2            : hasSection && section.part === 'PART 2',
        isPart5            : hasSection && section.part === 'PART 5',
        labelAfter_36      : q.Question_Sequence__c === 36,
        labelAfter_64      : q.Question_Sequence__c === 64,
        labelAfter_65      : q.Question_Sequence__c === 65,
        labelAfter_66      : q.Question_Sequence__c === 66,
        labelAfter_67      : q.Question_Sequence__c === 67,
        labelAfter_90      : q.Question_Sequence__c === 90,
        labelBefore_87     : q.Question_Sequence__c === 87,
        labelBefore_88     : q.Question_Sequence__c === 88,
        labelKey           : `lbl-${q.Question_Sequence__c}`,
        tableTriggerConfig,
        isTableQuestion,
        isNormalQuestion,
        isSignatureType,
    };
}

function buildRows(tableConfig, questions) {
    const bySeq = {};
    questions.forEach(q => { bySeq[q.Question_Sequence__c] = q; });

    return Array.from({ length: tableConfig.rows }, (_, rowIdx) => ({
        rowKey    : `${tableConfig.key}-row-${rowIdx}`,
        rowNumber : rowIdx + 1,
        cells     : tableConfig.columns.map(col => {
            const seq = col.sequences[rowIdx];
            const q   = bySeq[seq] || {};
            return {
                cellKey      : `${tableConfig.key}-cell-${rowIdx}-${seq}`,
                questionId   : q.Id          || '',
                inputType    : q.inputType   || 'text',
                required     : q.Required__c || false,
                isCurrency   : col.isCurrency  || false,
                isNotCurrency: !col.isCurrency,
            };
        }),
    }));
}

function attachTableDefs(questions) {
    return questions.map(q => {
        if (!q.tableTriggerConfig) return q;
        const t = q.tableTriggerConfig;
        return {
            ...q,
            tableDef : {
                title  : t.title,
                columns: t.columns.map((col, i) => ({
                    colKey     : `${t.key}-col-${i}`,
                    header     : col.header,
                    isCurrency : col.isCurrency || false,
                })),
                rows: buildRows(t, questions),
            },
        };
    });
}

export default class ContractorAllRiskProposal extends LightningElement {

    @api rid;
    companyLogo     = CGI_LOGO;
    companyLogoc    = ColinaLogo;
    questions       = [];
    isLoading       = false;
    hasLoadError    = false;
    carrier         = '';
    lob             = '';
    isLocked        = false;
    isPdfGenerating = false;

    _libsLoaded = null;

    label = {
        caiFormP1      : CIFormP1label,
        carFormP2      : CARFormP2Label,
        carFormP3      : CARFormP3Label,
        carFormP3_2    : CAIFormP3label2,
        carFormP3_3    : CAIFormP3label3,
        carFormP3_4    : CARFormP3Label4,
        carFormP3_5    : CARFormP3Label5,
        carFormP3_6    : CARFormP3Label6,
        carDeclaration : CARDeclaration,
        declarationL2  : DeclarationLabel2,
    };

    #answers       = {};
    #applicationId = null;
    #proposalId    = null;
    #pendingFill   = false;

    // ── Tracks the last known status to detect transitions ───────────────────
    _previousStatus  = null;
    // ── Guards against concurrent _loadData() calls ──────────────────────────
    _isLoadInFlight  = false;

    showToastMessage = false;
    toastMessage = '';
    toastVariant = 'success';
     proposalStatus = '';

    // ── Wire: LDS pushes updates automatically when tracked fields change ────
    // No polling needed — getRecord subscribes to the LDS real-time channel.
    @wire(getRecord, { recordId: '$rid', fields: PROPOSAL_FIELDS })
    wiredProposal({ error, data }) {
        if (error) {
            // Wire error is non-fatal — form data is loaded independently
            console.error('wiredProposal error:', error);
            return;
        }
        if (!data) return;

        const newStatus   = data.fields.INSA__Proposal_Status__c.value;
        this.proposalStatus = newStatus;

        const newIsLocked = newStatus === 'Approved';

        // Re-load form data on ANY status transition (Draft→Submitted, Submitted→Approved, etc.)
        // _previousStatus === null means this is the initial wire fire on page load — skip reload
        if (this._previousStatus !== null && this._previousStatus !== newStatus) {
            this._loadData();
        }

        this._previousStatus = newStatus;
        this.isLocked        = newIsLocked;
    }

    get showForm()       { return !this.isLoading && !this.hasLoadError; }
    get hasQuestions()   { return this.questions.length > 0; }
    get hasNoQuestions() { return !this.isLoading && !this.hasLoadError && this.questions.length === 0; }
    get totalQuestions() { return this.questions.length; }


    showEditableSignature  = false;

    connectedCallback() {
        this._libsLoaded = loadScript(this, HTML2CANVAS);
        this._loadData();

    //     isCurrentUser()
    // .then(result => {
    //     this.showEditableSignature = result;
    //     console.log('showEditableSignature---->:', result);
    // })
    // .catch(error => {
    //     console.error(error);
    // });

    isCurrentUser()
.then(result => {

    this.showEditableSignature =
        result && !this.isLocked;

    console.log(
        'showEditableSignature---->:',
        this.showEditableSignature
    );
})
.catch(error => {
    console.error(error);
});
}

get hideSubmitButton() {

    // Public site user
    if (this.showEditableSignature) {
        return false;
    }

    return !(
        this.proposalStatus === 'Draft' ||
        this.proposalStatus === 'Submitted'
    );
}

    // No disconnectedCallback needed — no intervals or subscriptions to clean up

    // renderedCallback() {
    //     if (!this.#pendingFill) return;
    //     this.#pendingFill = false;
    //     this.template.querySelectorAll('[data-id]').forEach(input => {
    //         const saved = this.#answers[input.dataset.id];
    //         if (saved == null) return;
    //         if (input.type === 'checkbox') {
    //             input.checked = (saved === 'Yes' || saved === 'true');
    //         } else {
    //             input.value = saved;
    //         }
    //     });
    // }

    renderedCallback() {

    if (!this.#pendingFill) {
        return;
    }

    this.#pendingFill = false;

    // Fill normal fields
    this.template.querySelectorAll('[data-id]').forEach(input => {

        const saved = this.#answers[input.dataset.id];

        if (saved == null) {
            return;
        }

        // Skip canvas
        if (input.tagName === 'CANVAS') {
            return;
        }

        if (input.type === 'checkbox') {

            input.checked =
                saved === 'Yes' ||
                saved === 'true';

        } else {

            input.value = saved;
        }
    });

    // Fill signature canvas
    this.questions.forEach(q => {

        if (!q.isSignatureType) {
            return;
        }

        const savedSignature = this.#answers[q.Id];

        if (!savedSignature) {
            return;
        }

        const canvas = this.template.querySelector(
            `canvas[data-id="${q.Id}"]`
        );

        if (!canvas) {
            return;
        }

        const ctx = canvas.getContext('2d');

        const img = new Image();

        img.onload = () => {

            ctx.clearRect(
                0,
                0,
                canvas.width,
                canvas.height
            );

            ctx.drawImage(
                img,
                0,
                0,
                canvas.width,
                canvas.height
            );
        };

        img.src = savedSignature;
    });
}

    async _loadData() {
        // Guard: skip if a load is already running
        if (this._isLoadInFlight) return;
        this._isLoadInFlight = true;
        this.isLoading       = true;
        this.hasLoadError    = false;
        try {
            const [result, saved] = await Promise.all([
                getQuestions({ proposalId: this.rid }),
                getResponses({ proposalId: this.rid }),
            ]);
            if (result) {
                this.#applicationId = result.applicationId || null;
                this.#proposalId    = result.proposalId    || this.rid;
                this.carrier        = result.carrier        || '';
                this.lob            = result.lob            || '';
                // this.isLocked       ;
                this.isLocked = result.isLocked || false;
                this.showEditableSignature =
                this.showEditableSignature && !this.isLocked;
                const enriched  = (result.questions || []).map(enrichQuestion);
                this.questions  = attachTableDefs(enriched);
            }
            if (saved && saved.length) await this._storeAndScheduleFill(saved);
        } catch (e) {
            this.hasLoadError = true;
            this._toast('Error', 'Failed to load form. Please refresh.', 'error');
        } finally {
            this.isLoading      = false;
            this._isLoadInFlight = false;
        }
    }

    // async _storeAndScheduleFill(savedResponses) {
    //     this.#answers = savedResponses.reduce((acc, r) => {
    //         if (r.LOB_Question__c && r.Answer__c != null) acc[r.LOB_Question__c] = r.Answer__c;
    //         return acc;
    //     }, {});
    //     if (this.isLocked) {
    //         await this._resolveSignatureDataUris();
    //         this._stampAnswers();
    //     } else {
    //         this.#pendingFill = true;
    //     }
    // }

    async _storeAndScheduleFill(savedResponses) {

    this.#answers = savedResponses.reduce((acc, r) => {

        if (r.LOB_Question__c && r.Answer__c != null) {
            acc[r.LOB_Question__c] = r.Answer__c;
        }

        return acc;

    }, {});

    // ALWAYS resolve signature image
    await this._resolveSignatureDataUris();

    // ALWAYS stamp answers
    this._stampAnswers();

    // Fill normal inputs
    this.#pendingFill = true;
}


    async _resolveSignatureDataUris() {
        const signatureQuestionIds = new Set(
            this.questions
                .filter(q => q.isSignatureType)
                .map(q => q.Id)
        );
        const fetchPromises = [];
        for (const [qId, answer] of Object.entries(this.#answers)) {
            if (
                signatureQuestionIds.has(qId) &&
                answer &&
                !answer.startsWith('data:') &&
                /^[a-zA-Z0-9]{15,18}$/.test(answer)
            ) {
                fetchPromises.push(
                    getSignatureBase64({ contentDocumentId: answer })
                        .then(base64 => {
                            if (base64) {
                                this.#answers[qId] = 'data:image/png;base64,' + base64;
                            }
                        })
                        .catch(() => {})
                );
            }
        }
        if (fetchPromises.length) await Promise.all(fetchPromises);
    }

    _stampAnswers() {
        this.questions = this.questions.map(q => {
            const base = {
                ...q,
                savedAnswer : this.#answers[q.Id] || '',
            };
            if (!q.tableDef) return base;
            return {
                ...base,
                tableDef : {
                    ...q.tableDef,
                    rows : q.tableDef.rows.map(row => ({
                        ...row,
                        cells : row.cells.map(cell => ({
                            ...cell,
                            savedAnswer : this.#answers[cell.questionId] || '',
                        })),
                    })),
                },
            };
        });
    }

    handleChange(event) {
        const id    = event.target.dataset.id || (event.detail && event.detail.name);
        const value = event.target.value !== undefined
            ? event.target.value
            : (event.detail && event.detail.value) || '';
        if (id && id !== 'undefined') this.#answers[id] = value;
    }

    handleCheckboxChange(event) {
        const id = event.target.dataset.id;
        if (id && id !== 'undefined') {
            this.#answers[id] = event.target.checked ? 'Yes' : 'No';
        }
    }

    // async handleSubmit() {
    //     if (!this._validateRequired()) {
    //         this._toast('Validation Error', 'Please fill in all required fields.', 'error');
    //         return;
    //     }
    //     const responses = Object.entries(this.#answers)
    //         .filter(([qId, value]) => qId && qId !== 'undefined' && value !== '' && value != null)
    //         .map(([qId, value]) => ({
    //             LOB_Question__c : qId,
    //             Answer__c       : value,
    //             Proposal__c     : this.#proposalId,
    //             Application__c  : this.#applicationId,
    //         }));
    //     if (!responses.length) {
    //         this._toast('Warning', 'Please answer at least one question before submitting.', 'warning');
    //         return;
    //     }
    //     this.isLoading = true;
    //     try {
    //         await saveResponses({ responses });

    //         // ✅ Notify LDS that this record may have changed.
    //         // This causes wiredProposal to re-fire with fresh data from the server.
    //         getRecordNotifyChange([{ recordId: this.rid }]);

    //         this._toast('Success', 'Responses saved successfully.', 'success');
    //         const saved = await getResponses({ proposalId: this.rid });
    //         if (saved && saved.length) await this._storeAndScheduleFill(saved);
    //     } catch (error) {
    //         this._toast('Error', (error?.body?.message) || 'An error occurred while saving.', 'error');
    //     } finally {
    //         this.isLoading = false;
    //     }
    // }



async handleSubmit() {

    if (!this._validateRequired()) {

        this._toast(
            'Validation Error',
            'Please fill in all required fields.',
            'error'
        );

        return;
    }

    this.isLoading = true;

    try {

        const responses = [];

        // ADD NEW LOOP HERE
        for (const q of this.questions) {

            const qId = q.Id;

            if (!qId) {
                continue;
            }

            let finalValue = this.#answers[qId] || '';

            const canvas = this.template.querySelector(
                `canvas[data-id="${qId}"]`
            );

            if (canvas) {

                const ctx = canvas.getContext('2d');

                const pixels = ctx.getImageData(
                    0,
                    0,
                    canvas.width,
                    canvas.height
                ).data;

                const isCanvasEmpty =
                    !pixels.some(channel => channel !== 0);

                if (isCanvasEmpty) {

                    finalValue = '';

                    delete this.#answers[qId];
                }

                else {

                    const dataUrl =
                        canvas.toDataURL('image/png');

                    const base64Data =
                        dataUrl.split(',')[1];

                    finalValue = await attachPdfToRecord({

                        proposalId: this.#proposalId,

                        base64Data: base64Data,

                        fileName:
                            `Signature_${qId}_${Date.now()}.png`
                    });

                    this.#answers[qId] = finalValue;

                    this.questions = this.questions.map(question => {

                        if (question.Id === qId) {

                            return {
                                ...question,
                                savedAnswer: dataUrl
                            };
                        }

                        return question;
                    });
                }
            }

            responses.push({

                LOB_Question__c: qId,

                Answer__c: finalValue,

                Proposal__c: this.#proposalId,

                Application__c: this.#applicationId,
            });
        }

        await saveResponses({ responses });

        getRecordNotifyChange([
            { recordId: this.rid }
        ]);

        const saved = await getResponses({
            proposalId: this.rid
        });
       

        if (saved?.length) {

            await this._storeAndScheduleFill(saved);

            await this._resolveSignatureDataUris();

            this._stampAnswers();
        }

        this._toast(
            'Success',
            'Form Submitted successfully',
            'success'
        );


    } catch (error) {

        console.error(error);

        this._toast(
            'Error',
            error?.body?.message ||
            error?.message ||
            'Save failed',
            'error'
        );

    } finally {

        this.isLoading = false;
    }
}

    async handleCreatePdf() {
        this.isPdfGenerating = true;
        try {
            await this._libsLoaded;
            const captureRoot = this.template.querySelector('[data-pdf-root]');
            if (!captureRoot) throw new Error('PDF capture root element not found.');
            const canvas = await window.HTML2CANVAS(captureRoot, {
                scale        : 2,
                useCORS      : true,
                allowTaint   : false,
                logging      : false,
                scrollX      : 0,
                scrollY      : -window.scrollY,
                windowWidth  : captureRoot.scrollWidth,
                windowHeight : captureRoot.scrollHeight,
            });
            const dataUri    = canvas.toDataURL('image/png');
            const base64Data = dataUri.split(',')[1];
            const proposalIdToUse = this.#proposalId || this.rid;
            const fileName   = `ContractorsInsuranceProposal_${new Date().toISOString().slice(0, 10)}.png`;
            await attachPdfToRecord({
                proposalId : proposalIdToUse,
                base64Data : base64Data,
                fileName   : fileName,
            });
            this._toast('PDF Created', `"${fileName}" has been attached to this record.`, 'success');
        } catch (err) {
            const msg = (err?.body?.message) || err?.message || 'An unexpected error occurred during PDF generation.';
            this._toast('PDF Generation Failed', msg, 'error');
        } finally {
            this.isPdfGenerating = false;
        }
    }

    _validateRequired() {
        let valid = true;
        this.template.querySelectorAll('[required]').forEach(input => {
            const empty = !input.value || !input.value.trim();
            input.classList.toggle('slds-has-error', empty);
            if (empty) valid = false;
        });
        return valid;
    }

    _sigDrawing  = false;
    _sigCanvasId = null;

    handleSignatureBegin(event) {
        event.preventDefault();
        const canvas  = event.currentTarget;
        const ctx     = canvas.getContext('2d');
        const rect    = canvas.getBoundingClientRect();
        const clientX = event.touches ? event.touches[0].clientX : event.clientX;
        const clientY = event.touches ? event.touches[0].clientY : event.clientY;
        ctx.beginPath();
        ctx.moveTo(clientX - rect.left, clientY - rect.top);
        this._sigDrawing  = true;
        this._sigCanvasId = canvas.dataset.id;
    }

    handleSignatureMove(event) {
        event.preventDefault();
        if (!this._sigDrawing) return;
        const canvas  = event.currentTarget;
        const ctx     = canvas.getContext('2d');
        const rect    = canvas.getBoundingClientRect();
        const clientX = event.touches ? event.touches[0].clientX : event.clientX;
        const clientY = event.touches ? event.touches[0].clientY : event.clientY;
        ctx.lineWidth   = 2;
        ctx.lineCap     = 'round';
        ctx.strokeStyle = '#000';
        ctx.lineTo(clientX - rect.left, clientY - rect.top);
        ctx.stroke();
    }

    handleSignatureEnd(event) {
        event.preventDefault();
        this._sigDrawing = false;
    }

    // handleSignatureClear(event) {
    //       if (!this.showEditableSignature) return;
    //     const qId    = event.currentTarget.dataset.id;
    //     const canvas = this.template.querySelector(`canvas[data-id="${qId}"]`);
    //     if (canvas) canvas.getContext('2d').clearRect(0, 0, canvas.width, canvas.height);
    //     delete this.#answers[qId];
    // }
  handleSignatureClear(event) {

    const qId = event.target.dataset.id;

    const canvas = this.template.querySelector(
        `canvas[data-id="${qId}"]`
    );

    if (!canvas) {
        return;
    }

    const ctx = canvas.getContext('2d');

    ctx.clearRect(
        0,
        0,
        canvas.width,
        canvas.height
    );

    // IMPORTANT
    // remove old signature value
    delete this.#answers[qId];

    // optional
    this.isDrawing = false;
}
    // async handleSignatureSave(event) {
    //      if (!this.showEditableSignature) return;
    //     const qId    = event.currentTarget.dataset.id;
    //     const canvas = this.template.querySelector(`canvas[data-id="${qId}"]`);
    //     if (!canvas) return;
    //     const dataUrl    = canvas.toDataURL('image/png');
    //     const base64Data = dataUrl.split(',')[1];
    //     const fileName   = `Signature_${qId}_${Date.now()}.png`;
    //     this.isLoading = true;
    //     try {
    //         const contentDocumentId = await attachPdfToRecord({
    //             proposalId : this.#proposalId,
    //             base64Data : base64Data,
    //             fileName   : fileName,
    //         });
    //         await saveResponses({
    //             responses : [{
    //                 LOB_Question__c : qId,
    //                 Answer__c       : contentDocumentId,
    //                 Proposal__c     : this.#proposalId,
    //                 Application__c  : this.#applicationId,
    //             }],
    //         });

    //         // ✅ Notify LDS after signature save as well
    //         getRecordNotifyChange([{ recordId: this.rid }]);

    //         this.#answers[qId] = dataUrl;
    //         this._toast('Signature Saved', 'Signature saved and attached to the proposal.', 'success');
    //     } catch (err) {
    //         const msg = (err?.body?.message) || err?.message || 'Signature could not be saved. Please try again.';
    //         this._toast('Error', msg, 'error');
    //     } finally {
    //         this.isLoading = false;
    //     }
    // }

   _toast(title, message, variant) {

    // Public Site User
    if (this.showEditableSignature) {

        this.title = title;
        this.toastMessage = message;
        this.toastVariant = variant;

        this.showToastMessage = true;

        setTimeout(() => {

            this.showToastMessage = false;

        }, 3000);

    }

    // Internal Salesforce User
    else {

        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant
            })
        );
    }
}

    get toastClass() {

    return `custom-toast ${this.toastVariant}`;
}
    get canvasWrapperClass() {
    return this.showEditableSignature
        ? 'signature-wrapper'
        :'signature-wrapper disabled-canvas'
} ;
}