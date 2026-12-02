// Hide WSO2 Label and Incomplete Fields Warning
document.addEventListener("DOMContentLoaded", () => {
    (function hideUnwantedUI() {

        const removeElements = () => {
            // Remove organization label
            document.querySelectorAll('.organization-label')
                .forEach(el => el.remove());

            // Remove incomplete fields / progress warning
            document.querySelectorAll('li.progress-item.warning')
                .forEach(el => el.remove());
        };

        const tryRemove = () => {
            removeElements();
            setTimeout(tryRemove, 300); // keep retrying for async renders
        };

        tryRemove();

        const observer = new MutationObserver(() => removeElements());
        observer.observe(document.body, {
            childList: true,
            subtree: true
        });

    })();
});