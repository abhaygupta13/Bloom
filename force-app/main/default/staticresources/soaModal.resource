/* Outer modal wrapper: remove padding that may be capping the height */
.slds-modal:has(:is(iframe[title="Statement of Account"], iframe[title="Receipt Statement"])) {
    padding: 0 !important;
}

/* Container: block layout (this is the version that grew the view) */
.slds-modal__container:has(:is(iframe[title="Statement of Account"], iframe[title="Receipt Statement"])) {
    display: block !important;
    position: relative !important;
    width: 96vw !important;
    max-width: 96vw !important;
    height: 92vh !important;
    max-height: 92vh !important;
    margin: 2vh auto !important;
}

/* Body: header and footer are about 175px together */
.slds-modal__container:has(:is(iframe[title="Statement of Account"], iframe[title="Receipt Statement"])) .slds-modal__content {
    overflow: hidden !important;
    padding: 0 !important;
    max-height: none !important;
    height: calc(92vh - 175px) !important;
}

.slds-modal__container:has(:is(iframe[title="Statement of Account"], iframe[title="Receipt Statement"])) .preview-container {
    height: calc(92vh - 175px) !important;
    overflow: hidden !important;
}

iframe[title="Statement of Account"],
iframe[title="Receipt Statement"] {
    display: block;
    width: 100% !important;
    height: calc(92vh - 175px) !important;
    border: 0;
}

/* X button: pin it back to the top-right */
.slds-modal__container:has(:is(iframe[title="Statement of Account"], iframe[title="Receipt Statement"])) .slds-modal__close {
    position: absolute !important;
    top: 0.5rem !important;
    right: 0 !important;
    left: auto !important;
}