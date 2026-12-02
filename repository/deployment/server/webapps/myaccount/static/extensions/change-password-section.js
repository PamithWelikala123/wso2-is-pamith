// Helper for React-controlled inputs
function setReactInputValue(input, value) {
    const setter = Object.getOwnPropertyDescriptor(input.__proto__, 'value').set;
    setter.call(input, value);
    input.dispatchEvent(new Event('input', { bubbles: true }));
    input.dispatchEvent(new Event('change', { bubbles: true }));
}

// Event delegation: catch Continue button click
document.addEventListener('click', function(event) {
    const btn = event.target.closest('[data-testid="change-password-confirmation-modal-actions-continue-button"]');
    if (!btn) return;

    // Clear individual password inputs
    const current = document.querySelector('[data-testid="change-password-current-password-field"] input');
    const newPass = document.querySelector('[data-testid="change-password-new-password-field"] input');

    if (current) setReactInputValue(current, '');
    if (newPass) setReactInputValue(newPass, '');

    console.log('');
}, true);

// Observe DOM changes and remove leading status/error codes
// from password validation messages (e.g. "22001 - Error message")
const observer = new MutationObserver(() => {
    const description = document.querySelector('[data-testid="alert-error-description"]');
    if (description && description.textContent.match(/^\d+\s*-\s*/)) {
        description.textContent = description.textContent.trim().replace(/^\d+\s*-\s*/, '');
    }
});

observer.observe(document.documentElement, { childList: true, subtree: true, attributes: true });

// Remove the "current" keyword from the invalid current password toast
// ("The current password you entered..." -> "The password you entered...")
function removeCurrentKeywordFromToast() {
    document.querySelectorAll('[data-testid="alert-error-description"]').forEach((description) => {
        if (description.textContent.match(/\bcurrent\s+password\b/i)) {
            description.textContent = description.textContent.replace(/\bcurrent\s+(password)\b/i, '$1');
        }
    });
}

const currentKeywordObserver = new MutationObserver(removeCurrentKeywordFromToast);

currentKeywordObserver.observe(document.documentElement, { childList: true, subtree: true, attributes: true });