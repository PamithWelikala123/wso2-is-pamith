function updateProfileCompletion() {
    const mandatoryItem = document.querySelector(
        ".vertical-step-progress .progress-item"
    );

    const progress = document.querySelector(".account-status-progress");

    if (!mandatoryItem || !progress) {
        setTimeout(updateProfileCompletion, 100);
        return;
    }

    const match = mandatoryItem.textContent.match(
        /(\d+)\s+out\s+of\s+(\d+)\s+mandatory/i
    );

    if (match && match[1] === match[2]) {
        progress.setAttribute("data-percent", "100");

        const bar = progress.querySelector(".bar");
        if (bar) {
            bar.style.width = "100%";
        }

        const label = progress.querySelector(".label");
        if (label) {
            label.textContent =
                "Your profile completion is at 100%";
        }
    }
}

function handleOverviewClick() {
    setTimeout(updateProfileCompletion, 100);
}

window.addEventListener("load", () => {
    const headScript = document.getElementById("head-script");

    if (!headScript || headScript.getAttribute("data-page-id") === "preauth") {
        return;
    }

    updateProfileCompletion();

    // Handle Overview button click
    document.addEventListener("click", (event) => {
        const overview = event.target.closest(
            'a[data-componentid="side-panel-items-overview"]'
        );

        if (overview) {
            handleOverviewClick();
        }
    });
});