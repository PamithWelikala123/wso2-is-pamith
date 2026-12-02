function addJSLibrary(src) {
    const script = document.createElement("script");
    script.src = src;
    script.type = "text/javascript";
    document.head.appendChild(script);
}

function addHTMLToHeader(nodes) {
    const header = document.querySelector(".app-header");
    if (!header) {
        setTimeout(() => addHTMLToHeader(nodes), 100);
        return;
    }

    const newDiv = document.createElement("div");
    newDiv.innerHTML = nodes.trim();
    header.insertBefore(newDiv.firstChild, header.firstChild);
}

function addLinkToLogo(url) {
    const logo = document.querySelector(".portal-logo");
    if (!logo) {
        setTimeout(() => addLinkToLogo(url), 100);
        return;
    }
    if (logo.dataset.linkAttached === "true") {
        return;
    }

    const logoClone = logo.cloneNode(true);

    logoClone.addEventListener("click", () => window.location.href = url);
    logoClone.dataset.linkAttached = "true";

    const link = document.createElement("a");
    link.href = url;
    logo.parentNode.replaceChild(link, logo);
    link.appendChild(logoClone);
}

window.addEventListener('load', () => {
    const headScript = document.getElementById("head-script");
    if (!headScript || headScript.getAttribute("data-page-id") === "preauth") {
        return;
    }

    addJSLibrary("https://cdn.jsdelivr.net/npm/@govtechsg/sgds-web-component@2.1.2/components/Masthead/index.umd.min.js");

    addHTMLToHeader(` 
        <div id="sg-government-banner"> 
            <sgds-masthead></sgds-masthead> 
        </div> 
    `);

    addLinkToLogo("/catalogue/apis");
});