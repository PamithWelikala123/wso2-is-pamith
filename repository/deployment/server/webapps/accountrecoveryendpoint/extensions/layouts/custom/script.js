// Purpose of usage field
document.addEventListener('DOMContentLoaded', function() {
    const dropdown = document.querySelector('.ui.selection.dropdown.sign-up-form-dropdown-purpose');

    if (!dropdown) return;

    function updateDropdownHeight() {
        const selectedItems = dropdown.querySelectorAll('.ui.label'); // Semantic UI adds .ui.label for selected items
        if (window.innerWidth>=1280 && window.innerWidth<1440) {
            if (selectedItems.length > 3) {
                dropdown.style.height = 'auto !important';
                dropdown.style.maxHeight = '88px';
            } else {
                dropdown.style.height = '40px';
                dropdown.style.maxHeight = '';
            }
        } else {
            if (selectedItems.length > 3) {
                dropdown.style.height = 'auto !important';
                dropdown.style.maxHeight = '88px';
            } else {
                dropdown.style.height = 'var(--form-input-height)';
                dropdown.style.maxHeight = '';
            }
        }

    }

    if (typeof $ !== 'undefined' && $(dropdown).dropdown) {
        $(dropdown).dropdown({
            onChange: updateDropdownHeight
        });
    }

    // Call it initially in case there are preselected values
    updateDropdownHeight();
});

// Custom username validation with JSP error message handling
document.addEventListener("DOMContentLoaded", function () {
    const usernameInput = document.getElementById("username");
    const errorMsgDiv = document.getElementById("error-msg");
    const serverErrorMsgDiv = document.getElementById("server-error-msg");
    const submitButton = document.getElementById("registrationSubmit");

    if (!usernameInput || !submitButton) return;

    submitButton.addEventListener("click", function (event) {
        const value = usernameInput.value.trim();
        const usernameRegex = /^[^\s\/@\\]+$/;

        // Clear previous messages
        if (errorMsgDiv) {
            errorMsgDiv.hidden = true;
            errorMsgDiv.textContent = "";
        }

        if (serverErrorMsgDiv) {
            serverErrorMsgDiv.hidden = true;
        }

        // If empty, let default "required" validation handle it
        if (!value) {
            usernameInput.setCustomValidity(""); // Clear custom message
            return;
        }

        // Validate custom rule: must contain at least one letter
        if (!usernameRegex.test(value)) {
            const message = `Invalid username`;

            // Show custom error
            if (errorMsgDiv) {
                errorMsgDiv.textContent = message;
                errorMsgDiv.hidden = false;
            }

            // Clear the input field
            usernameInput.value = "";

            // Prevent form submission
            usernameInput.setCustomValidity(message);
            event.preventDefault();
        } else {
            // Clear validity if everything is fine
            usernameInput.setCustomValidity("");
        }
    });
});

/**
 * Validate Semantic UI dropdowns before form submission with inline error popup
 * Prevents form submission until all required dropdowns are selected
 * @param {string} formId - ID of the form
 * @param {string} dropdownId - ID of the Semantic UI dropdown
 * @param {string} errorMessage - Message to show if validation fails
 */
function validateDropdownOnSubmit(formId, dropdownId, errorMessage) {
    document.addEventListener('DOMContentLoaded', function() {
        const form = document.getElementById(formId);
        const dropdown = $('#' + dropdownId);

        if (!form || !dropdown.length) return;

        // Create validation popup if it doesn't exist
        let validationPopup = dropdown.parent().find('.validation-popup');
        if (!validationPopup.length) {
            validationPopup = $(`
                <div class="validation-popup">
                    <div class="validation-icon">!</div>
                    <div class="validation-message">${errorMessage || 'This field is required.'}</div>
                </div>
            `);
            dropdown.parent().append(validationPopup);
        }

        // Remove error when value is selected
        dropdown.dropdown({
            onChange: function() {
                dropdown.removeClass('error');
                validationPopup.removeClass('show');
            }
        });

        // Hide popup if clicking anywhere outside
        document.addEventListener('click', function(event) {
            if (!dropdown.parent()[0].contains(event.target)) {
                validationPopup.removeClass('show');
                dropdown.removeClass('error');
            }
        });

        // Attach once, not inside document click
        document.getElementById(dropdownId).addEventListener('click', function() {
            validationPopup.removeClass('show');
            dropdown.removeClass('error');
        });

        // Use 'submit' event with capture phase for higher priority
        form.addEventListener('submit', function(e) {
            const value = dropdown.dropdown('get value');
            const trimmedValue = value ? String(value).trim() : '';

            // Remove existing error first
            dropdown.removeClass('error');
            validationPopup.removeClass('show');

            if (!trimmedValue) {
                // STOP form submission immediately
                e.preventDefault();
                // e.stopPropagation();
                e.stopImmediatePropagation();

                dropdown.addClass('error');
                validationPopup.addClass('show');

                $('html, body').animate({
                    scrollTop: validationPopup.offset().top - 100 // adjust offset
                }, 400, function() {
                    // Focus after scrolling completes
                    validationPopup.attr('tabindex', '-1').focus();
                });

                return false;
            }
        }, true); // Use capture phase (true) for priority execution
    });
}

// Remove Terms and Secret Key labels from the registration form
document.addEventListener("DOMContentLoaded", function () {
    var registerForm = document.getElementById("register"); // form ID

    if (registerForm) {
        var labels = registerForm.getElementsByTagName("label");

        // Loop backwards to safely remove elements
        for (var i = labels.length - 1; i >= 0; i--) {
            var label = labels[i];
            var text = label.textContent.trim();

            if (
                text === "Terms" ||
                text === "Secret Key" ||
                text === "Account Disabled" ||
                text === "Account Locked" ||
                text === "External Digital Bunker Alias" ||
                text === "External DPP2 Alias" ||
                (text.includes("Organization") && text.includes("Other")) ||
                (text.includes("Purpose") && text.includes("Other"))
            ) {
                label.classList.add("hidden-by-js")
                label.remove(); // completely remove from DOM
            }
        }
    }
});

// Prevent removing dropdown values after invalid input error form the user
document.addEventListener('DOMContentLoaded', function () {
    const form = document.getElementById('register');
    if (!form) return;

    // Initialize all dropdowns
    $(form).find('.ui.dropdown').each(function() {
        $(this).dropdown();
    });

    // Save/restore "other" fields (purpose + org role) so they are not cleared/hidden when dropdowns are refreshed on submit
    const otherFieldConfigs = [
        { fieldId: 'purpose-other-field', inputId: 'purpose-other-input', claimId: 'purpose-other-claim' },
        { fieldId: 'orgrole-other-field', inputId: 'orgrole-other-input', claimId: 'orgrole-other-claim' }
    ];
    function saveOtherFieldValues() {
        return otherFieldConfigs.map(function (cfg) {
            const otherInput = document.getElementById(cfg.inputId);
            const otherClaim = document.getElementById(cfg.claimId);
            if (!otherInput || !otherClaim) return null;
            const value = otherInput.value.trim();
            if (!value && otherClaim.value === 'N/A') return null;
            return { config: cfg, input: value, claim: otherClaim.value };
        }).filter(Boolean);
    }
    function restoreOtherFieldValues(savedList) {
        if (!savedList || !savedList.length) return;
        savedList.forEach(function (saved) {
            const cfg = saved.config;
            const otherInput = document.getElementById(cfg.inputId);
            const otherClaim = document.getElementById(cfg.claimId);
            const otherField = document.getElementById(cfg.fieldId);
            if (!otherInput || !otherClaim) return;
            otherInput.value = saved.input;
            otherClaim.value = saved.claim;
            if (saved.input || saved.claim !== 'N/A') {
                if (otherField) otherField.style.display = 'block';
                otherInput.setAttribute('required', 'required');
            }
        });
    }

    // Function to restore dropdown display text from hidden input
    function restoreDropdownText() {
        const otherFieldsSaved = saveOtherFieldValues();
        form.querySelectorAll('.ui.dropdown').forEach(dropdownEl => {
            const $dropdown = $(dropdownEl);
            const hiddenInput = $dropdown.find('input[type="hidden"]')[0];

            if (!hiddenInput || !hiddenInput.value.trim()) {
                return;
            }

            const rawValue = hiddenInput.value.trim();
            const isMultiple = $dropdown.hasClass('multiple');

            // Refresh before setting values
            $dropdown.dropdown('refresh');

            if (isMultiple) {
                // Multiple dropdown expects array values
                const valuesArray = rawValue
                    .split(',')
                    .map(v => v.trim())
                    .filter(v => v);

                // Clear old labels & apply values
                $dropdown.dropdown('clear');
                $dropdown.dropdown('set selected', valuesArray);

            } else {
                // Single dropdown behavior
                $dropdown.dropdown('set selected', rawValue);

                // Fallback for missing text
                const textEl = $dropdown.find('.text');
                if (textEl.length && !textEl.text().trim()) {
                    textEl.text(rawValue);
                }
            }
        });
        restoreOtherFieldValues(otherFieldsSaved);
    }

    // Run once after a short delay (Semantic UI needs rendering time)
    setTimeout(restoreDropdownText, 100);

    // On submit button click
    form.querySelectorAll('button[type="submit"], input[type="submit"]').forEach(button => {
        button.addEventListener('click', restoreDropdownText);
    });

    // On submit event
    form.addEventListener('submit', function() {
        restoreDropdownText();
    });

    // On focus back (after validation popup)
    // form.addEventListener('focusin', restoreDropdownText);
});
