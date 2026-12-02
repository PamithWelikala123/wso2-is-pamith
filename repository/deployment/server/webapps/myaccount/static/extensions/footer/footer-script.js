const HIDE_FOOTER_TEST_IDS = [
    "app-header-dropdown-link-Logout",
    "user-sessions-component-settings-section-user-sessions-terminate-all-button",
    "network-error-modal-confirm-button"
];

const HIDE_FOOTER_COMPONENT_IDS = [
    "user-active-sessions-terminate-modal-terminate-all-btn"
];

document.addEventListener(
    "click",
    e => {
        const path = e.composedPath?.() || [];

        const matchedEl = path.find(el =>
            (el?.dataset?.testid &&
                HIDE_FOOTER_TEST_IDS.includes(el.dataset.testid)) ||
            (el?.dataset?.componentid &&
                HIDE_FOOTER_COMPONENT_IDS.includes(el.dataset.componentid))
        );

        if (matchedEl) {
            const shadowHost = [...document.body.children].find(
                el => el.shadowRoot
            );

            const footer =
                shadowHost?.shadowRoot?.querySelector(".sgds-footer");

            if (footer) {
                // Defer slightly to let React finish
                setTimeout(() => {
                    footer.style.display = "none";
                }, 0);
            }
        }
    },
    true // capture is still OK
);

function hideDefaultFooter() {
    const hideFooter = (footer) => footer.style.display = "none";

    // Hide if already exists
    const existingFooter = document.getElementById("app-footer");
    if (existingFooter) hideFooter(existingFooter);

    // Observe future insertions
    const observer = new MutationObserver((mutations) => {
        mutations.forEach(mutation => {
            mutation.addedNodes.forEach(node => {
                if (node.id === "app-footer") hideFooter(node);
                // Also check nested footers
                if (node.querySelectorAll) {
                    node.querySelectorAll("#app-footer").forEach(hideFooter);
                }
            });
        });
    });

    observer.observe(document.body, { childList: true, subtree: true });
}

function addCustomFooter(html) {
    const container = document.querySelector(".app-container") || document.body;
    const footerWrapper = document.createElement("div");

    // Create shadow root for style isolation
    const shadow = footerWrapper.attachShadow({ mode: "open" });

    // Add the SGDS CSS link inside the shadow root
    const link = document.createElement("link");
    link.rel = "stylesheet";
    link.href = "https://cdn.jsdelivr.net/npm/@govtechsg/sgds@1.4.0/css/sgds.css";

    // Add footer HTML
    const footerContent = document.createElement("div");
    footerContent.innerHTML = html.trim();

    // Append style + content into the shadow root
    shadow.appendChild(link);
    shadow.appendChild(footerContent);

    container.appendChild(footerWrapper);
}

window.addEventListener("load", () => {
    hideDefaultFooter();

    const { apiMarketplaceLinks, helpLinks, legalLinks, socialLinks, lastUpdatedDate, mpaLogo } = window.footerConfig;

    const buildLinks = (links, tag = 'p', classes = '', target = '_self', isImg = false) =>
        links.map(link => isImg
            ? `<li class="${classes}">
                   <p>
                       <a target="${target}" href="${link.href}">
                           <img src="${link.iconSrc}" alt="${link.iconAlt}">
                       </a>
                   </p>
               </li>`
            : `<${tag} class="${classes}">
                   <a target="${target}" href="${link.href}">${link.label}</a>
               </${tag}>`
        ).join('');

    const footerHTML = `
        <footer class="sgds-footer">
            <div class="top-section">
                <div class="sgds-container is-fluid">
                    <div class="row">
                        <div class="col">
                            <h5 class="has-text-white is-size-5-mobile"><b>OCEANS-X</b></h5>
                        </div>
                    </div>
                    <div class="row">
                        <div class="col is-3">
                            <p class="has-text-white">Your Gateway to Trusted Maritime Data.</p>
                            <p>Powered by</p>
                            <p>
                                ${mpaLogo.map(logo => `<img src="${logo.iconSrc}" alt="${logo.iconAlt}">`).join('')}
                            </p>
                        </div>
                        <div class="col is-3">
                            ${buildLinks(apiMarketplaceLinks)};
                        </div>
                    </div>
                    <div class="row">
                        <div class="col is-6"></div>
                        <div class="col is-6 is-right-desktop-only">
                            <ul>
                                ${buildLinks(helpLinks, 'li', 'is-inline-block-desktop-only', '_blank')}
                                <li class="is-gap-mobile-only"></li>
                                ${buildLinks(socialLinks, 'li', 'social-link v-align', '_blank', true)}
                            </ul>
                        </div>
                    </div>
                </div>
            </div>
             <div class="bottom-section">
                 <div class="sgds-container is-fluid">
                     <div class="row is-multiline">
                        <div class="col is-6">
                            <ul>
                                ${buildLinks(legalLinks,'li')};
                            </ul>
                        </div>
                        <div class="col is-6 has-text-right-desktop">
                            <p class="is-hidden-touch"> © 2026 Government of Singapore. ${lastUpdatedDate}</p>
                            <p class="is-hidden-desktop">© 2026 Government of Singapore.</p>
                            <p class="is-hidden-desktop last-updated">${lastUpdatedDate}</p>
                        </div>
                     </div>
                 </div>
             </div>
        </footer>               
    `;

    addCustomFooter(footerHTML);
});
