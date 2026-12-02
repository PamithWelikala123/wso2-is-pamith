// Claim dropdown configuration for the My Account profile page.
// Values must match the self-registration lists in accountrecoveryendpoint
// Resources.properties (orgSize.*, orgRole.*, purpose.*) so that values saved
// at sign-up are pre-selected here.
//
// required: saving is blocked while no value is selected (requiredMessage).
// aliases: older stored values that should pre-select the item.
// otherField: free-text claim that is required when one of triggerValues is
// selected and is saved as naValue otherwise.
(function () {
    function getCountryCodeItems() {
        if (!window.CountryList || typeof window.CountryList.getAll !== "function") {
            console.warn("[claim-dropdowns] CountryList library is not available; country code dropdown disabled.");
            return [];
        }

        return window.CountryList.getAll().map(c => ({
            value: c.dial_code,
            label: `${c.name} (${c.dial_code})`
        }));
    }

    window.dropdownConfigs = [
        {
            inputName: "orgSize",
            placeholder: "Select your organization size",
            items: [
                { value: "1-10 Employees", label: "1-10 Employees" },
                { value: "11-50 Employees", label: "11-50 Employees" },
                { value: "51-250 Employees", label: "51-250 Employees" },
                { value: "251-1,000 Employees", label: "251-1,000 Employees" },
                // "1,000 Employees" was saved by an earlier version of this page.
                { value: "1,000+ Employees", label: "1,000+ Employees", aliases: ["1,000 Employees"] },
                { value: "Individual/Freelancer", label: "Individual/Freelancer" }
            ]
        },
        {
            inputName: "orgRole",
            placeholder: "Select your role in the organization",
            required: true,
            requiredMessage: "Please select your role in the organization.",
            items: [
                { value: "Developer/Engineer", label: "Developer/Engineer" },
                { value: "Data Analyst/Scientist", label: "Data Analyst/Scientist" },
                { value: "Product Manager", label: "Product Manager" },
                { value: "Executive/Decision Maker", label: "Executive/Decision Maker" },
                { value: "Academic/Researcher", label: "Academic/Researcher" },
                { value: "Student", label: "Student" },
                { value: "Others", label: "Others" }
            ],
            otherField: {
                otherInputName: "otherOrgRole",
                triggerValues: ["Others"],
                naValue: "N/A",
                placeholder: "Please specify your role in the organization",
                requiredMessage: "Please specify your role in the organization."
            }
        },
        {
            inputName: "purpose",
            placeholder: "Select your purpose of usage",
            multiple: true,
            required: true,
            requiredMessage: "Please select at least one purpose of usage.",
            items: [
                { value: "Mobile App", label: "Mobile App" },
                { value: "Website/Portal", label: "Website/Portal" },
                { value: "Research", label: "Research" },
                { value: "Student Project", label: "Student Project" },
                { value: "Others", label: "Others" }
            ],
            otherField: {
                otherInputName: "otherPurpose",
                triggerValues: ["Others"],
                naValue: "N/A",
                placeholder: "Please specify your purpose of usage",
                requiredMessage: "Please specify your purpose of usage."
            }
        },
        {
            inputName: "code",
            placeholder: "Select your country code",
            items: getCountryCodeItems()
        }
    ];
})();
