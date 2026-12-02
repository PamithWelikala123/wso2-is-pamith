// Custom username validate
document.addEventListener("DOMContentLoaded", function () {
    const usernameInput = document.getElementById("username");

    if (!usernameInput) return;

    usernameInput.addEventListener("input", function () {
        const value = this.value.trim();

        // Email-like patterns to block
        const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

        if (emailPattern.test(value) || value.includes("@")) {
            this.setCustomValidity("Please enter your username, instead of your email address.");
        } else {
            this.setCustomValidity("");
        }
    });
});