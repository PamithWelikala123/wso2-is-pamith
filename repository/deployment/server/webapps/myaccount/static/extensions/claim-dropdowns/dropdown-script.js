// Turns the profile claim inputs listed in window.dropdownConfigs into
// Semantic UI dropdowns and handles the "Others" free-text claims.
// Saving a required dropdown claim without a value is blocked.
//
// "Others" handling (otherField in the config):
// - While editing the parent claim, an inline text input is shown when a
//   trigger value ("Others") is selected. Saving is blocked until it is filled.
// - The other claim is saved in the same SCIM PATCH as the parent claim:
//   the typed text when "Others" is selected, otherwise naValue ("N/A").
// - In view mode the other claim row is shown only when the parent claim
//   contains "Others". Editing that row opens the parent claim editor instead.
//
// Multi-select claims are single-valued in the SCIM schema
// (scim2-schema-extension.config) and are saved as "A,B". If a claim is
// returned as a multi-valued attribute, it is shown as "A, B" in view mode.
//
// My Account sends API requests through the Asgardeo auth SDK. With the
// default "webWorker" storage the request is posted to the SDK web worker
// ({ type: "http-request", data: <axios config> }), otherwise it is sent with
// axios (XMLHttpRequest) from the page, so both paths are intercepted.
(function () {
    "use strict";

    const LOG_PREFIX = "[claim-dropdowns]";
    const ENTERPRISE_SCHEMA = "urn:ietf:params:scim:schemas:extension:enterprise:2.0:User";
    const SCIM_ME_URL = /\/scim2\/Me(\?|$)/;
    const DELIMITER = ",";
    const DEFAULT_TRIGGERS = ["Others"];
    const DEFAULT_NA_VALUE = "N/A";

    const configs = normalizeConfigs(window.dropdownConfigs);
    const otherConfigs = configs.filter(cfg => cfg.otherField);

    // Text typed into the inline "other" inputs, keyed by the other claim name.
    const pendingOther = {};

    // Parent claim whose inline "other" input should be focused once its editor
    // opens and the input is shown: { claim, expires }.
    let focusOtherFor = null;
    const FOCUS_REQUEST_TIMEOUT = 2000;

    // ---- Config ----

    function normalizeConfigs(raw) {
        return (Array.isArray(raw) ? raw : []).filter(cfg => {
            if (!cfg || !cfg.inputName || !Array.isArray(cfg.items) || !cfg.items.length) {
                return false;
            }

            if (cfg.multiple) {
                // Multi-select values are stored delimiter separated, so an item
                // containing the delimiter could never be read back correctly.
                cfg.items = cfg.items.filter(item => {
                    const valid = !String(item.value).includes(DELIMITER);
                    if (!valid) {
                        console.warn(`${LOG_PREFIX} "${item.value}" contains "${DELIMITER}" and is skipped for "${cfg.inputName}".`);
                    }
                    return valid;
                });
            }

            if (cfg.otherField && cfg.otherField.otherInputName) {
                cfg.otherField = Object.assign({
                    triggerValues: DEFAULT_TRIGGERS,
                    naValue: DEFAULT_NA_VALUE
                }, cfg.otherField);
            } else {
                delete cfg.otherField;
            }

            return true;
        });
    }

    // ---- Value helpers ----

    function toValues(value, multiple) {
        const text = String(value ?? "").trim();
        if (!text) return [];
        return multiple
            ? text.split(DELIMITER).map(v => v.trim()).filter(Boolean)
            : [text];
    }

    function hasTrigger(values, otherField) {
        const triggers = otherField.triggerValues.map(t => String(t).trim().toLowerCase());
        return values.some(v => triggers.includes(String(v).trim().toLowerCase()));
    }

    // Maps a stored value (or one of its aliases) to the configured item value.
    function resolveItemValue(cfg, value) {
        const v = String(value).trim().toLowerCase();
        const item = cfg.items.find(i =>
            String(i.value).toLowerCase() === v ||
            (i.aliases || []).some(a => String(a).toLowerCase() === v)
        );
        return item ? item.value : null;
    }

    // ---- DOM helpers ----

    function testId(claim, suffix) {
        return `profile-schema-mobile-editing-section-${claim}-${suffix}`;
    }

    function byTestId(id, root = document) {
        return root.querySelector(`[data-testid="${CSS.escape(id)}"]`);
    }

    function getEditInput(claim) {
        return document.querySelector(`input[name="${CSS.escape(claim)}"]`);
    }

    function findRow(claim) {
        const anchor = getEditInput(claim) ||
            byTestId(testId(claim, "edit-button")) ||
            byTestId(testId(claim, "placeholder")) ||
            byTestId(testId(claim, "save-button"));
        return anchor ? anchor.closest('[data-testid="profile-schema-list-item"]') : null;
    }

    function isEditing(claim) {
        return Boolean(getEditInput(claim) || byTestId(testId(claim, "save-button")));
    }

    function getViewDescription(claim) {
        const row = findRow(claim);
        if (!row || byTestId(testId(claim, "placeholder"), row)) return null;
        return row.querySelector(".description");
    }

    // React renders a multi-valued claim as one text node per value.
    function getValueTextNodes(description) {
        return [...description.childNodes].filter(n => n.nodeType === Node.TEXT_NODE && n.nodeValue.trim());
    }

    function stripSeparator(text) {
        return text.replace(/,\s*$/, "").trim();
    }

    // Saved value of a claim, read from the view mode text of its row.
    // Multiple values are returned delimiter separated.
    function getSavedClaimValue(claim) {
        const description = getViewDescription(claim);
        if (!description) return "";

        const nodes = getValueTextNodes(description);
        if (nodes.length > 1) {
            return nodes.map(n => stripSeparator(n.nodeValue)).join(DELIMITER);
        }
        return description.textContent.trim();
    }

    // Shows multi-valued claims as "A, B" instead of "AB".
    function formatMultiValueDescriptions() {
        configs.filter(cfg => cfg.multiple).forEach(cfg => {
            const description = getViewDescription(cfg.inputName);
            if (!description) return;

            const nodes = getValueTextNodes(description);
            nodes.forEach((node, index) => {
                const value = stripSeparator(node.nodeValue);
                const text = index < nodes.length - 1 ? `${value}, ` : value;
                if (node.nodeValue !== text) node.nodeValue = text;
            });
        });
    }

    // Sets the value of a React-controlled input so React picks it up.
    function setReactInputValue(input, value) {
        const setter = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, "value").set;
        setter.call(input, value);
        input.dispatchEvent(new Event("input", { bubbles: true }));
        input.dispatchEvent(new Event("change", { bubbles: true }));
        // React 17+ synthesizes onBlur from focusout; the profile form validates on blur.
        input.dispatchEvent(new FocusEvent("focusout", { bubbles: true }));
    }

    // ---- Dropdown ----

    function createSelect(cfg) {
        const select = document.createElement("select");
        select.dataset.customDropdownFor = cfg.inputName;
        select.className = cfg.multiple
            ? "ui fluid multiple search selection dropdown"
            : "ui fluid search selection dropdown";
        select.multiple = Boolean(cfg.multiple);

        // Semantic UI uses the empty option as the placeholder text.
        const placeholder = document.createElement("option");
        placeholder.value = "";
        placeholder.textContent = cfg.placeholder || "Select an option";
        select.appendChild(placeholder);

        cfg.items.forEach(item => {
            const option = document.createElement("option");
            option.value = item.value;
            option.textContent = item.label;
            select.appendChild(option);
        });

        return select;
    }

    function setupDropdown(cfg) {
        if (!window.jQuery || !window.jQuery.fn.dropdown) return;

        const input = getEditInput(cfg.inputName);
        if (!input || input.dataset.claimDropdown) return;

        input.dataset.claimDropdown = "true";
        input.style.display = "none";

        const multiple = Boolean(cfg.multiple);
        const select = createSelect(cfg);
        input.insertAdjacentElement("afterend", select);

        const $select = window.jQuery(select);
        let applying = false;

        $select.dropdown({
            fullTextSearch: true,
            onChange: function (value) {
                if (applying) return;

                const joined = Array.isArray(value) ? value.join(DELIMITER) : (value || "");
                setReactInputValue(input, joined);
                if (joined) setRequiredError(cfg, false);
                updateOtherField(cfg);
            }
        });

        if (cfg.otherField) {
            createOtherField(cfg, input);
        }

        // Created last so it is placed directly below the dropdown.
        if (cfg.required) {
            createRequiredError(cfg, input);
        }

        // Shows the React input value in the dropdown. Stored aliases are
        // replaced with the configured value so the next save normalizes them.
        const applyInputValue = () => {
            const stored = toValues(input.value, multiple);
            const resolved = stored.map(v => resolveItemValue(cfg, v));
            const known = resolved.filter(Boolean);

            applying = true;
            if (multiple) {
                $select.dropdown("set exactly", known);
            } else if (known.length) {
                $select.dropdown("set selected", known[0]);
            }
            applying = false;

            const normalized = known.join(DELIMITER);
            if (known.length === stored.length && normalized !== input.value) {
                setReactInputValue(input, normalized);
            }

            updateOtherField(cfg);
            return stored.length;
        };

        // React may fill the input after it is rendered.
        let tries = 0;
        const hydrate = () => {
            if (!input.isConnected) return;
            if (!applyInputValue() && ++tries < 10) {
                setTimeout(hydrate, 100);
            }
        };
        hydrate();
    }

    // ---- Required validation ----

    function createErrorLabel(message) {
        const error = document.createElement("div");
        error.className = "ui basic red pointing prompt label";
        error.textContent = message || "This field is required.";
        error.style.display = "none";
        return error;
    }

    function createRequiredError(cfg, input) {
        const error = createErrorLabel(cfg.requiredMessage);
        error.dataset.requiredFor = cfg.inputName;
        (input.closest(".ui.input") || input).insertAdjacentElement("afterend", error);
    }

    function setRequiredError(cfg, visible) {
        const error = document.querySelector(`[data-required-for="${CSS.escape(cfg.inputName)}"]`);
        if (!error) return;

        error.style.display = visible ? "" : "none";

        // Semantic UI wrapper created around the select.
        const dropdown = document.querySelector(`select[data-custom-dropdown-for="${CSS.escape(cfg.inputName)}"]`)?.parentNode;
        dropdown?.classList.toggle("error", visible);
    }

    function isRequiredMissing(cfg) {
        const input = getEditInput(cfg.inputName);
        return Boolean(cfg.required && input && !toValues(input.value, cfg.multiple).length);
    }

    // ---- Inline "other" input ----

    function getOtherWrapper(cfg) {
        return document.querySelector(`[data-other-for="${CSS.escape(cfg.inputName)}"]`);
    }

    function createOtherField(cfg, input) {
        const { otherInputName, naValue, placeholder, requiredMessage } = cfg.otherField;

        const wrapper = document.createElement("div");
        wrapper.className = "claim-dropdown-other-field";
        wrapper.dataset.otherFor = cfg.inputName;
        wrapper.style.marginTop = "1em";
        wrapper.style.display = "none";

        const inputContainer = document.createElement("div");
        inputContainer.className = "ui fluid input";

        const otherInput = document.createElement("input");
        otherInput.type = "text";
        otherInput.autocomplete = "off";
        otherInput.placeholder = placeholder || "";
        otherInput.setAttribute("aria-label", placeholder || otherInputName);
        inputContainer.appendChild(otherInput);

        const error = createErrorLabel(requiredMessage);

        wrapper.appendChild(inputContainer);
        wrapper.appendChild(error);

        // Start from the saved value; "N/A" means nothing was specified.
        const saved = getSavedClaimValue(otherInputName);
        pendingOther[otherInputName] = saved.toLowerCase() === String(naValue).toLowerCase() ? "" : saved;
        otherInput.value = pendingOther[otherInputName];

        otherInput.addEventListener("input", () => {
            pendingOther[otherInputName] = otherInput.value;
            setOtherError(cfg, false);
        });

        (input.closest(".ui.input") || input).insertAdjacentElement("afterend", wrapper);
    }

    function updateOtherField(cfg) {
        if (!cfg.otherField) return;

        const wrapper = getOtherWrapper(cfg);
        const input = getEditInput(cfg.inputName);
        if (!wrapper || !input) return;

        const show = hasTrigger(toValues(input.value, cfg.multiple), cfg.otherField);
        wrapper.style.display = show ? "" : "none";
        if (!show) setOtherError(cfg, false);

        focusPendingOtherInput();
    }

    function setOtherError(cfg, visible) {
        const wrapper = getOtherWrapper(cfg);
        if (!wrapper) return;

        wrapper.classList.toggle("error", visible);
        wrapper.querySelector(".prompt").style.display = visible ? "" : "none";
        if (visible) wrapper.querySelector("input").focus();
    }

    function isOtherMissing(cfg) {
        const input = getEditInput(cfg.inputName);
        if (!input || !hasTrigger(toValues(input.value, cfg.multiple), cfg.otherField)) return false;

        const text = (pendingOther[cfg.otherField.otherInputName] || "").trim();
        return !text || text.toLowerCase() === String(cfg.otherField.naValue).toLowerCase();
    }

    // Blocks the claim save while a required dropdown is empty or "Others"
    // is selected without a value.
    function blockInvalidSave(event) {
        for (const cfg of configs) {
            if (!cfg.required && !cfg.otherField) continue;

            const save = byTestId(testId(cfg.inputName, "save-button"));
            if (!save) continue;

            const isSave = event.type === "submit"
                ? event.target.contains(save)
                : save.contains(event.target);
            if (!isSave) continue;

            if (isRequiredMissing(cfg)) {
                event.preventDefault();
                event.stopImmediatePropagation();
                setRequiredError(cfg, true);
            } else if (cfg.otherField && isOtherMissing(cfg)) {
                event.preventDefault();
                event.stopImmediatePropagation();
                setOtherError(cfg, true);
            }
        }
    }

    // The other claim is edited together with its parent, so editing the
    // other claim row opens the parent claim editor instead.
    function redirectOtherRowEdit(event) {
        for (const cfg of otherConfigs) {
            const other = cfg.otherField.otherInputName;
            const trigger = event.target.closest(
                `[data-testid="${testId(other, "edit-button")}"], [data-testid="${testId(other, "placeholder")}"]`
            );
            if (!trigger) continue;

            event.preventDefault();
            event.stopImmediatePropagation();

            focusOtherFor = { claim: cfg.inputName, expires: Date.now() + FOCUS_REQUEST_TIMEOUT };
            const openParent = byTestId(testId(cfg.inputName, "edit-button")) ||
                byTestId(testId(cfg.inputName, "placeholder"));
            if (openParent) openParent.click();
            scheduleSync();
            return;
        }
    }

    // ---- View mode ----

    function syncOtherRows() {
        for (const cfg of otherConfigs) {
            const other = cfg.otherField.otherInputName;
            const row = findRow(other);
            if (!row) continue;

            // While the parent is edited the inline input replaces the row.
            const visible = isEditing(other) || (
                !isEditing(cfg.inputName) &&
                hasTrigger(toValues(getSavedClaimValue(cfg.inputName), cfg.multiple), cfg.otherField)
            );

            const display = visible ? "" : "none";
            if (row.style.display !== display) row.style.display = display;
        }
    }

    function focusPendingOtherInput() {
        if (!focusOtherFor) return;

        if (Date.now() > focusOtherFor.expires) {
            focusOtherFor = null;
            return;
        }

        const wrapper = document.querySelector(`[data-other-for="${CSS.escape(focusOtherFor.claim)}"]`);
        if (!wrapper || wrapper.style.display === "none") return;

        focusOtherFor = null;
        // Run after React's own autofocus of the (hidden) claim input.
        setTimeout(() => wrapper.querySelector("input").focus(), 0);
    }

    // ---- SCIM /Me interception ----

    function isScimMePatch(method, url) {
        return String(method || "").toUpperCase() === "PATCH" && SCIM_ME_URL.test(String(url || ""));
    }

    // Adds the other claims to a PATCH that updates their parent claims.
    // Returns true when the patch was changed.
    function preparePatch(patch) {
        if (!patch || !Array.isArray(patch.Operations)) return false;

        let changed = false;

        for (const op of patch.Operations) {
            const attributes = op && op.value && op.value[ENTERPRISE_SCHEMA];
            if (!attributes || typeof attributes !== "object") continue;

            for (const cfg of otherConfigs) {
                if (!(cfg.inputName in attributes)) continue;

                const { otherInputName, naValue } = cfg.otherField;

                if (hasTrigger(toValues(attributes[cfg.inputName], cfg.multiple), cfg.otherField)) {
                    const text = (pendingOther[otherInputName] || "").trim();
                    if (text) {
                        attributes[otherInputName] = text;
                        changed = true;
                    }
                } else {
                    attributes[otherInputName] = naValue;
                    changed = true;
                }
            }
        }

        return changed;
    }

    // Applies preparePatch to a request body (object or JSON string).
    function rewritePatchBody(body) {
        try {
            if (typeof body === "string") {
                const patch = JSON.parse(body);
                return preparePatch(patch) ? JSON.stringify(patch) : body;
            }

            if (body && typeof body === "object") {
                preparePatch(body);
            }
        } catch (e) {
            console.warn(`${LOG_PREFIX} Could not update the profile PATCH request.`, e);
        }

        return body;
    }

    // Requests sent through the auth SDK web worker.
    function installWorkerInterceptor() {
        if (!window.Worker || window.__claimDropdownWorkerInterceptor) return;
        window.__claimDropdownWorkerInterceptor = true;

        const nativePostMessage = Worker.prototype.postMessage;

        Worker.prototype.postMessage = function (message) {
            const request = message && message.type === "http-request" ? message.data : null;

            if (request && isScimMePatch(request.method, request.url)) {
                request.data = rewritePatchBody(request.data);
            }

            return nativePostMessage.apply(this, arguments);
        };
    }

    // Requests sent with axios from the page (non web worker storage).
    function installXhrInterceptor() {
        if (window.__claimDropdownXhrInterceptor) return;
        window.__claimDropdownXhrInterceptor = true;

        const proto = XMLHttpRequest.prototype;
        const nativeOpen = proto.open;
        const nativeSend = proto.send;

        proto.open = function (method, url) {
            this.__claimDropdownScimPatch = isScimMePatch(method, url);
            return nativeOpen.apply(this, arguments);
        };

        proto.send = function (body) {
            if (this.__claimDropdownScimPatch) {
                body = rewritePatchBody(body);
            }

            return nativeSend.call(this, body);
        };
    }

    // ---- Boot ----

    let syncScheduled = false;

    function scheduleSync() {
        if (syncScheduled) return;
        syncScheduled = true;
        requestAnimationFrame(() => {
            syncScheduled = false;
            sync();
        });
    }

    function sync() {
        configs.forEach(setupDropdown);
        formatMultiValueDescriptions();
        syncOtherRows();
        focusPendingOtherInput();
    }

    function start() {
        if (!window.jQuery || !window.jQuery.fn.dropdown) {
            console.warn(`${LOG_PREFIX} jQuery/Semantic UI is not available; claim dropdowns are disabled.`);
        }

        document.addEventListener("click", redirectOtherRowEdit, true);
        document.addEventListener("click", blockInvalidSave, true);
        document.addEventListener("submit", blockInvalidSave, true);

        new MutationObserver(scheduleSync).observe(document.body, {
            childList: true,
            subtree: true,
            characterData: true
        });
        sync();
    }

    // Must be installed before the SPA bundles (deferred) send any request.
    installWorkerInterceptor();
    installXhrInterceptor();

    if (document.readyState === "loading") {
        document.addEventListener("DOMContentLoaded", start);
    } else {
        start();
    }
})();
