<%--
  ~ Copyright (c) 2016, WSO2 Inc. (http://www.wso2.org) All Rights Reserved.
  ~
  ~  WSO2 Inc. licenses this file to you under the Apache License,
  ~  Version 2.0 (the "License"); you may not use this file except
  ~  in compliance with the License.
  ~  You may obtain a copy of the License at
  ~
  ~    http://www.apache.org/licenses/LICENSE-2.0
  ~
  ~ Unless required by applicable law or agreed to in writing,
  ~ software distributed under the License is distributed on an
  ~ "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
  ~ KIND, either express or implied.  See the License for the
  ~ specific language governing permissions and limitations
  ~ under the License.
  --%>
<%@ page contentType="text/html;charset=UTF-8" language="java" %>

<%@ page import="org.apache.commons.collections.CollectionUtils" %>
<%@ page import="org.apache.commons.collections.MapUtils" %>
<%@ page import="org.apache.commons.lang.ArrayUtils" %>
<%@ page import="org.apache.commons.lang.StringUtils" %>
<%@ page import="org.owasp.encoder.Encode" %>
<%@ page import="org.wso2.carbon.identity.application.authentication.endpoint.util.Constants" %>
<%@ page import="org.wso2.carbon.identity.application.authentication.framework.util.FrameworkUtils" %>
<%@ page import="org.wso2.carbon.identity.captcha.util.CaptchaUtil" %>
<%@ page import="org.wso2.carbon.identity.mgt.constants.SelfRegistrationStatusCodes" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.IdentityManagementEndpointConstants" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.IdentityManagementServiceUtil" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.IdentityManagementEndpointUtil" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.client.ApiException" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.client.api.ReCaptchaApi" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.client.model.ReCaptchaProperties" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.client.PreferenceRetrievalClient" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.client.SelfRegistrationMgtClient" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.client.SelfRegistrationMgtClientException" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.client.api.UsernameRecoveryApi" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.client.model.Claim" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.client.model.User" %>
<%@ page import="org.wso2.carbon.identity.core.util.IdentityTenantUtil" %>
<%@ page import="org.wso2.carbon.utils.multitenancy.MultitenantConstants" %>
<%@ page import="org.wso2.carbon.utils.multitenancy.MultitenantUtils" %>
<%@ page import="java.io.File" %>
<%@ page import="java.util.Arrays" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.Locale" %>
<%@ page import="java.util.Map" %>
<%@ page import="java.util.TreeMap" %>
<%@ page import="org.json.JSONObject" %>
<%@ page import="java.util.List,java.util.ArrayList,java.util.Map,java.util.HashMap,java.util.Locale" %>
<%@ page import="com.google.i18n.phonenumbers.PhoneNumberUtil" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.Collections" %>
<%@ page import="java.util.Comparator" %>
<%@ page import="java.util.HashMap" %>

<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<%@ taglib prefix="layout" uri="org.wso2.identity.apps.taglibs.layout.controller" %>

<jsp:directive.include file="includes/localize.jsp"/>
<jsp:directive.include file="tenant-resolve.jsp"/>
<jsp:directive.include file="includes/layout-resolver.jsp"/>

<%
    boolean error = IdentityManagementEndpointUtil.getBooleanValue(request.getAttribute("error"));
    String errorMsg = IdentityManagementEndpointUtil.getStringValue(request.getAttribute("errorMsg"));
    SelfRegistrationMgtClient selfRegistrationMgtClient = new SelfRegistrationMgtClient();
    Integer defaultPurposeCatId = null;
    JSONObject usernameValidityResponse;
    String username = request.getParameter("username");
    String consentPurposeGroupName = "SELF-SIGNUP";
    String consentPurposeGroupType = "SYSTEM";
    String JIT = "JIT";
    String[] missingClaimList = new String[0];
    String[] missingClaimDisplayName = new String[0];
    Map<String, Claim> uniquePIIs = null;
    boolean piisConfigured = false;
    PreferenceRetrievalClient preferenceRetrievalClient = new PreferenceRetrievalClient();
    Boolean isShowUsernameUnavailabilityEnabled = preferenceRetrievalClient.checkSelfRegistrationShowUsernameUnavailability(tenantDomain);
    Boolean isAccountVerificationEnabled = preferenceRetrievalClient.checkSelfRegistrationSendConfirmationOnCreation(tenantDomain);

    String numOfSubmission = null;
    if (((String) request.getAttribute("numOfSubmission")) != null) {
        numOfSubmission = (String) request.getAttribute("numOfSubmission");
    }
    if (request.getParameter(Constants.MISSING_CLAIMS) != null) {
        missingClaimList = request.getParameter(Constants.MISSING_CLAIMS).split(",");
    }
    if (request.getParameter("missingClaimsDisplayName") != null) {
        missingClaimDisplayName = request.getParameter("missingClaimsDisplayName").split(",");
    }
    boolean allowchangeusername = Boolean.parseBoolean(request.getParameter("allowchangeusername"));
    boolean skipSignUpEnableCheck = Boolean.parseBoolean(request.getParameter("skipsignupenablecheck"));
    boolean isPasswordProvisionEnabled = Boolean.parseBoolean(request.getParameter("passwordProvisionEnabled"));
    boolean isSaaSApp = Boolean.parseBoolean(request.getParameter("isSaaSApp"));
    String callback = Encode.forHtmlAttribute(request.getParameter("callback"));
    String emailUsernameEnable = application.getInitParameter("EnableEmailUserName");
    if (StringUtils.isNotBlank(emailUsernameEnable) && Boolean.parseBoolean(emailUsernameEnable)) {
        if (StringUtils.countMatches(username, IdentityManagementEndpointConstants.TENANT_DOMAIN_SEPARATOR) == 1) {
            username = username + IdentityManagementEndpointConstants.TENANT_DOMAIN_SEPARATOR + tenantDomain;
        }
    }

    if (skipSignUpEnableCheck) {
        consentPurposeGroupName = JIT;
    }

    String tenantQualifiedUsername = username;
    if (!MultitenantUtils.isEmailUserName() && FrameworkUtils.retainEmailDomainOnProvisioning() &&
            consentPurposeGroupName == JIT && username.contains(IdentityManagementEndpointConstants.TENANT_DOMAIN_SEPARATOR) && tenantDomain != null) {
        if (username.split(IdentityManagementEndpointConstants.TENANT_DOMAIN_SEPARATOR).length == 2) {
            tenantQualifiedUsername = username + IdentityManagementEndpointConstants.TENANT_DOMAIN_SEPARATOR + tenantDomain;
        }
    }

    User user = IdentityManagementServiceUtil.getInstance().resolveUser(tenantQualifiedUsername, tenantDomain, isSaaSApp);

    if (StringUtils.isEmpty(username)) {
        request.setAttribute("error", true);
        request.setAttribute("errorMsg", IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Pick.username"));
        request.getRequestDispatcher("register.do").forward(request, response);
        return;
    }


    try {
        usernameValidityResponse = selfRegistrationMgtClient.checkUsernameValidityStatus(user, skipSignUpEnableCheck);
    } catch (SelfRegistrationMgtClientException e) {
        request.setAttribute("error", true);
        request.setAttribute("errorMsg", IdentityManagementEndpointUtil
                .i18n(recoveryResourceBundle, "Something.went.wrong.while.registering.user") + Encode
                .forHtmlContent(username) + IdentityManagementEndpointUtil
                .i18n(recoveryResourceBundle, "Please.contact.administrator"));

        if (allowchangeusername) {
            request.getRequestDispatcher("register.do").forward(request, response);
        } else {
            IdentityManagementEndpointUtil.addErrorInformation(request, e);
            request.getRequestDispatcher("error.jsp").forward(request, response);
            return;
        }
        return;
    }

    if (StringUtils.isBlank(callback)) {
        callback = IdentityManagementEndpointUtil.getUserPortalUrl(
                application.getInitParameter(IdentityManagementEndpointConstants.ConfigConstants.USER_PORTAL_URL), tenantDomain);
    }

    ReCaptchaApi reCaptchaApi = new ReCaptchaApi();
    try {
        ReCaptchaProperties reCaptchaProperties = reCaptchaApi.getReCaptcha(tenantDomain, true, "ReCaptcha",
                "self-registration");

        if (reCaptchaProperties.getReCaptchaEnabled()) {
            Map<String, List<String>> headers = new HashMap<>();
            headers.put("reCaptcha", Arrays.asList(String.valueOf(true)));
            headers.put("reCaptchaAPI", Arrays.asList(reCaptchaProperties.getReCaptchaAPI()));
            headers.put("reCaptchaKey", Arrays.asList(reCaptchaProperties.getReCaptchaKey()));
            IdentityManagementEndpointUtil.addReCaptchaHeaders(request, headers);
        }
    } catch (ApiException e) {
        request.setAttribute("error", true);
        request.setAttribute("errorMsg", e.getMessage());
        request.getRequestDispatcher("error.jsp").forward(request, response);
        return;
    }

    Integer userNameValidityStatusCode = usernameValidityResponse.getInt("code");
    session.setAttribute("userNameValidityStatusCode", userNameValidityStatusCode);
    if (!SelfRegistrationStatusCodes.CODE_USER_NAME_AVAILABLE.equalsIgnoreCase(userNameValidityStatusCode.toString())) {
        String errorCode = String.valueOf(userNameValidityStatusCode);
        if (allowchangeusername || !skipSignUpEnableCheck) {
            request.setAttribute("error", true);
            request.setAttribute("errorCode", userNameValidityStatusCode);
            if (usernameValidityResponse.has("message")) {
                if (usernameValidityResponse.get("message") instanceof String) {
                    request.setAttribute("errorMessage", usernameValidityResponse.getString("message"));
                }
            }
            if (!(isAccountVerificationEnabled && !isShowUsernameUnavailabilityEnabled) ||
                    !SelfRegistrationStatusCodes.ERROR_CODE_USER_ALREADY_EXISTS.equalsIgnoreCase(errorCode)) {
                request.getRequestDispatcher("register.do").forward(request, response);
                return;
            }
        } else {
            if (SelfRegistrationStatusCodes.ERROR_CODE_INVALID_TENANT.equalsIgnoreCase(errorCode)) {
                errorMsg = "Invalid tenant domain - " + user.getTenantDomain() + ".";
            } else if (SelfRegistrationStatusCodes.ERROR_CODE_USER_ALREADY_EXISTS.equalsIgnoreCase(errorCode)) {
                errorMsg = "Username '" + username + "' is already taken.";
            } else if (SelfRegistrationStatusCodes.CODE_USER_NAME_INVALID.equalsIgnoreCase(errorCode)) {
                errorMsg = user.getUsername() + " is an invalid user name. Please pick a valid username.";
            } else if (SelfRegistrationStatusCodes.ERROR_CODE_INVALID_USERSTORE.equalsIgnoreCase(errorCode)) {
                errorMsg = "Invalid user store domain - " + user.getRealm() + ".";
            }
            request.setAttribute("errorMsg", errorMsg + " Please contact the administrator to fix this issue.");
            request.setAttribute("errorCode", errorCode);
            request.getRequestDispatcher("error.jsp").forward(request, response);
            return;
        }
    }
    String purposes = selfRegistrationMgtClient.getPurposes(user.getTenantDomain(), consentPurposeGroupName,
            consentPurposeGroupType);
    boolean hasPurposes = StringUtils.isNotEmpty(purposes);
    Claim[] claims = new Claim[0];

    /**
     * Change consentDisplayType to "template" inorder to use a custom html template.
     * other Default values are "row" and "tree".
     */
    String consentDisplayType = "row";

    if (hasPurposes) {
        defaultPurposeCatId = selfRegistrationMgtClient.getDefaultPurposeId(user.getTenantDomain());
        uniquePIIs = IdentityManagementEndpointUtil.getUniquePIIs(purposes);
    }

    List<Claim> claimsList;
    UsernameRecoveryApi usernameRecoveryApi = new UsernameRecoveryApi();
    try {
        claimsList = usernameRecoveryApi.claimsGet(user.getTenantDomain(), false);
        uniquePIIs = IdentityManagementEndpointUtil.fillPiisWithClaimInfo(uniquePIIs, claimsList);
        if (MapUtils.isNotEmpty(uniquePIIs)) {
            claims = uniquePIIs.values().toArray(new Claim[0]);
            piisConfigured = true;
        }
        IdentityManagementEndpointUtil.addReCaptchaHeaders(request, usernameRecoveryApi.getApiClient().getResponseHeaders());

    } catch (ApiException e) {
        IdentityManagementEndpointUtil.addErrorInformation(request, e);
        request.getRequestDispatcher("error.jsp").forward(request, response);
        return;
    }
%>
<%
    boolean reCaptchaEnabled = false;
    if (request.getAttribute("reCaptcha") != null && "TRUE".equalsIgnoreCase((String) request.getAttribute("reCaptcha"))) {
        reCaptchaEnabled = true;
    } else if (request.getParameter("reCaptcha") != null && Boolean.parseBoolean(request.getParameter("reCaptcha"))) {
        reCaptchaEnabled = true;
    }
%>
<%!
    /**
     * Retrieve all county codes and country display names and
     * store into a map where key/value pair is defined as the
     * country code/country display name.
     *
     * @return {Map<string, string>}
     */
    private Map<String, String> getCountryList() {
        String[] countryCodes = Locale.getISOCountries();

        Map<String, String> mapCountries = new TreeMap<>();

        for (String countryCode : countryCodes) {
            Locale locale = new Locale("", countryCode);
            String country_code = locale.getCountry();
            String country_display_name = locale.getDisplayCountry();
            mapCountries.put(country_code, country_display_name);
        }

        return mapCountries;
    }
%>

<%-- Data for the layout from the page --%>
<%
    layoutData.put("containerSize", "large");
%>

<%-- UI customized (start) --%>
<%!
    /**
     * Build list of countries with ISO code, display name, and phone code.
     */
    private List<Map<String, String>> getCountryListWithPhoneCodes(
            ResourceBundle resourceBundle) {

        String[] countryCodes = Locale.getISOCountries();
        List<Map<String, String>> listCountries = new ArrayList<>();

        PhoneNumberUtil phoneUtil = PhoneNumberUtil.getInstance();

        for (String countryCode : countryCodes) {

            Locale locale = new Locale("", countryCode);

            String isoCode = locale.getCountry();
            String displayName = locale.getDisplayCountry();

            int phoneCode = phoneUtil.getCountryCodeForRegion(isoCode);

            if (phoneCode <= 0) {
                continue;
            }

            Map<String, String> countryData = new HashMap<>();

            countryData.put("isoCode", isoCode);
            countryData.put("name", displayName);

            // Keep the existing behavior for all countries.
            String displayPhoneCode = "+" + phoneCode;

            /*
             * Only override countries that use the shared +1
             * country calling code.
             */
            if (phoneCode == 1) {

                String key = "custom.country.code." + isoCode;

                String configuredPhoneCode =
                        IdentityManagementEndpointUtil.i18n(
                                resourceBundle, key);

                /*
                 * i18n() returns the key itself when the property
                 * does not exist, so only use the value when it
                 * is actually configured.
                 */
                if (configuredPhoneCode != null
                        && !configuredPhoneCode.equals(key)
                        && !configuredPhoneCode.trim().isEmpty()) {

                    displayPhoneCode = configuredPhoneCode;
                }
            }

            countryData.put("phoneCode", displayPhoneCode);

            listCountries.add(countryData);
        }
        return listCountries;
    }
%>

<%!
    /**
     * Render dynamic HTML items from a resource bundle based on a key prefix.
     * Iterates through sequentially numbered keys (e.g., prefix1, prefix2, ...)
     * until a key is not found in the bundle.
     *
     * @param bundle       The resource bundle containing the localized values.
     * @param keyPrefix    The prefix for the keys to retrieve (e.g., "password.requirement.").
     * @param htmlTemplate The HTML template containing a {value} placeholder for the localized value.
     * @param out          The JSP writer used to output the rendered HTML.
     * @throws IOException If writing to the JSP output fails.
     */
    public void renderDynamicItems(java.util.ResourceBundle bundle, String keyPrefix, String htmlTemplate, javax.servlet.jsp.JspWriter out) throws java.io.IOException {
        int i = 1;
        while (true) {
            String key = keyPrefix + i;
            String value = IdentityManagementEndpointUtil.i18n(bundle, key);

            if (value == null || value.equals(key)) {
                break;
            }

            out.print(htmlTemplate.replace("{value}", value));
            i++;
        }
    }
%>
<%-- UI customized (end) --%>

<!doctype html>
<html lang="en-US">
<head>
    <%-- header --%>
    <%
        File headerFile = new File(getServletContext().getRealPath("extensions/header.jsp"));
        if (headerFile.exists()) {
    %>
    <jsp:include page="extensions/header.jsp"/>
    <% } else { %>
    <jsp:include page="includes/header.jsp"/>
    <% } %>

    <%
        if (reCaptchaEnabled) {
            String reCaptchaAPI = CaptchaUtil.reCaptchaAPIURL();
    %>
    <script src='<%=(reCaptchaAPI)%>'></script>
    <%
        }
    %>
    <link rel="stylesheet" href="libs/addons/calendar.min.css"/>
</head>
<body class="login-portal layout recovery-layout">
<layout:main layoutName="<%= layout %>" layoutFileRelativePath="<%= layoutFileRelativePath %>" data="<%= layoutData %>">
    <layout:component componentName="ProductHeader">
        <%-- product-title --%>
        <%
            File productTitleFile = new File(getServletContext().getRealPath("extensions/product-title.jsp"));
            if (productTitleFile.exists()) {
        %>
        <jsp:include page="extensions/product-title.jsp"/>
        <% } else { %>
        <jsp:include page="includes/product-title.jsp"/>
        <% } %>
    </layout:component>
    <layout:component componentName="MainSection">

        <%-- UI customized (start) --%>
        <div class="sign-up-form-container">
            <ol class="c-stepper">
                <li class="c-stepper__item">
                    <h5 class="c-stepper__title">1</h5>
                    <p class="c-stepper__desc">Enter Particulars</p>
                </li>
                <li class="c-stepper__item">
                    <h5 class="c-stepper__title">2</h5>
                    <p class="c-stepper__desc">Activate Account</p>
                </li>
                <li class="c-stepper__item">
                    <h5 class="c-stepper__title">3</h5>
                    <p class="c-stepper__desc">Setup 2FA</p>
                </li>
            </ol>
                <%-- UI customized (end) --%>

            <div class="ui segment sign-up-form"> <%-- UI customized --%>

                <h2>
                    <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Create.account")%>
                </h2>
                    <%-- UI customized --%>
                    <%-- content --%>
                <div class="segment-form">
                    <% if (skipSignUpEnableCheck) { %>
                    <form class="ui large form" action="../commonauth" method="post" id="register" autocomplete="off">
                                <% } else { %>
                        <form class="ui large form" action="processregistration.do" method="post" id="register"
                              autocomplete="off">
                                    <% } %>

                            <div class="">
                                <% if (error) { %>
                                <% if (reCaptchaEnabled) { %>
                                <script>
                                    if (typeof grecaptcha !== "undefined") {
                                        grecaptcha.reset();
                                    }
                                </script>
                                <% } %>
                                <div class="ui negative message" id="server-error-msg">
                                    <%=IdentityManagementEndpointUtil.i18nBase64(recoveryResourceBundle, errorMsg)%>
                                </div>
                                <% } %>

                                <div class="ui negative message" id="error-msg" hidden="hidden">
                                </div>
                                <input id="isSaaSApp" name="isSaaSApp" type="hidden"
                                       value="<%=isSaaSApp%>">
                                <% if (isPasswordProvisionEnabled || !skipSignUpEnableCheck) { %>

                                    <%-- UI customized--%>

                            </div>
                                <%-- UI customized--%>
                                <%-- validation --%>
                            <div>
                                <div id="regFormError" class="ui negative message" style="display:none"></div>
                                <div id="regFormSuc" class="ui positive message" style="display:none"></div>

                                <% Claim firstNamePII =
                                        uniquePIIs.get(IdentityManagementEndpointConstants.ClaimURIs.FIRST_NAME_CLAIM);
                                    Claim lastNamePII =
                                            uniquePIIs.get(IdentityManagementEndpointConstants.ClaimURIs.LAST_NAME_CLAIM);
                                    if (firstNamePII != null) {
                                        String firstNameValue = request.getParameter(IdentityManagementEndpointConstants.ClaimURIs.FIRST_NAME_CLAIM);
                                %>
                                <% if (lastNamePII != null) { %>
                                <div class="two fields">
                                    <% } %>
                                    <div class="<% if (firstNamePII.getRequired() || !piisConfigured) {%> required <%}%> field sign-up-form-field half"> <%-- UI customized --%>
                                        <label for="firstname" class="control-label">
                                            <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "First.name")%>
                                        </label>
                                        <input type="text" name="http://wso2.org/claims/givenname" class="form-control"
                                               id="firstname" placeholder="John"
                                               autocomplete="off" <%-- UI customized --%>
                                                <% if (firstNamePII.getRequired() || !piisConfigured) {%> required <%}%>
                                                <% if (skipSignUpEnableCheck && StringUtils.isNotEmpty(firstNameValue)) { %>
                                               value="<%= Encode.forHtmlAttribute(firstNameValue)%>" disabled <% } %>>
                                    </div>
                                    <%}%>

                                    <%
                                        if (lastNamePII != null) {
                                            String lastNameValue =
                                                    request.getParameter(IdentityManagementEndpointConstants.ClaimURIs.LAST_NAME_CLAIM);
                                    %>
                                    <div class="<% if (lastNamePII.getRequired() || !piisConfigured) {%> required <%}%> field sign-up-form-field half"> <%-- UI customized --%>
                                        <label for="lastname" class="control-label">
                                            <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Last.name")%>
                                        </label>
                                        <input type="text" name="http://wso2.org/claims/lastname" class="form-control"
                                               id="lastname" placeholder="Doe"
                                               autocomplete="off" <%-- UI customized --%>
                                                <% if (lastNamePII.getRequired() || !piisConfigured) {%> required <%}%>
                                                <% if (skipSignUpEnableCheck && StringUtils.isNotEmpty(lastNameValue)) { %>
                                               value="<%= Encode.forHtmlAttribute(lastNameValue)%>" disabled <% } %>>

                                    </div>
                                    <% if (firstNamePII != null) {%>
                                </div>
                                <% } %>
                                <%}%>
                                <div class="field">
                                    <input id="username" name="username" type="hidden"
                                           value="<%=Encode.forHtmlAttribute(username)%>"
                                           class="form-control required usrName usrNameLength">
                                </div>
                                <div class="field"></div>
                                <input id="numOfSubmission" name="numOfSubmission" type="hidden"
                                       value="<%=numOfSubmission%>"
                                       class="form-control required usrName usrNameLength">
                            </div>
                            <div class="two fields">
                                <div class="required field sign-up-form-field half"> <%-- UI customized --%>
                                    <label for="password" class="control-label">
                                        <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Password")%>
                                            <%-- UI customized (start) --%>
                                        <span class="info-icon">
                                                    <svg width="24" height="24" viewBox="0 0 24 24" fill="none"
                                                         xmlns="http://www.w3.org/2000/svg">
                                                        <path d="M12 21C16.9706 21 21 16.9706 21 12C21 7.02944 16.9706 3 12 3C7.02944 3 3 7.02944 3 12C3 16.9706 7.02944 21 12 21Z"
                                                              stroke="#565A5C" stroke-width="2"
                                                              stroke-linejoin="round"></path>
                                                        <path d="M12 17V17.01" stroke="#565A5C" stroke-width="2"
                                                              stroke-linecap="round" stroke-linejoin="round"></path>
                                                        <path d="M12 13.5011C11.9816 13.1765 12.0692 12.8547 12.2495 12.5842C12.4299 12.3136 12.6933 12.109 13 12.0011C13.3759 11.8574 13.7132 11.6284 13.9856 11.3321C14.2579 11.0358 14.4577 10.6804 14.5693 10.2937C14.6809 9.9071 14.7013 9.49984 14.6287 9.10401C14.5562 8.70818 14.3928 8.33459 14.1513 8.01266C13.9099 7.69072 13.597 7.42923 13.2373 7.24876C12.8776 7.06829 12.4809 6.97378 12.0785 6.97267C11.6761 6.97155 11.2789 7.06386 10.9182 7.24233C10.5576 7.4208 10.2432 7.68055 10 8.00114"
                                                              stroke="#565A5C" stroke-width="2" stroke-linecap="round"
                                                              stroke-linejoin="round"></path>
                                                    </svg>

                                                    <div class="tooltip-box">
                                                        <strong><%= IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "password.requirements.title") %></strong>
                                                        <ul>
                                                            <%
                                                                renderDynamicItems(
                                                                        recoveryResourceBundle,
                                                                        "password.requirement.",
                                                                        "<li>{value}</li>",
                                                                        out
                                                                );
                                                            %>
                                                        </ul>
                                                    </div>
                                                </span>
                                            <%-- UI customized (end) --%>

                                    </label>
                                    <input id="password" name="password" type="password"
                                           class="form-control" autocomplete="off" required> <%-- UI customized --%>
                                </div>
                                <div class="required field sign-up-form-field half"> <%-- UI customized --%>
                                    <label for="password2" class="control-label">
                                        <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Confirm.password")%>
                                    </label>
                                    <input id="password2" name="password2" type="password" class="form-control"
                                           data-match="reg-password" autocomplete="off"
                                           required> <%-- UI customized --%>
                                </div>
                            </div>

                                    <% Claim emailNamePII =
                                            uniquePIIs.get(IdentityManagementEndpointConstants.ClaimURIs.EMAIL_CLAIM);
                                        if (emailNamePII != null) {
                                            String emailValue =
                                                    request.getParameter(IdentityManagementEndpointConstants.ClaimURIs.EMAIL_CLAIM);
                                    %>
                            <div class="<% if (emailNamePII.getRequired() || !piisConfigured) {%> required <%}%> field sign-up-form-field full"> <%-- UI customized --%>
                                <label for="email" class="control-label">
                                    <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Email")%>
                                </label>
                                <input id="email" type="email" name="http://wso2.org/claims/emailaddress"
                                       autocomplete="off"
                                       class="form-control"
                                       data-validate="email"
                                        <% if (MultitenantUtils.isEmailUserName()) { %>
                                       value="<%= user.getUsername()%>" readonly
                                        <% } %>
                                        <% if (emailNamePII.getValidationRegex() != null) {
                                                    String pattern = Encode.forHtmlContent(emailNamePII.getValidationRegex());
                                                    String[] patterns = pattern.split("\\\\@");
                                                    String regex = StringUtils.join(patterns, "@");
                                            %>
                                       pattern="<%= regex %>"
                                        <% } %>
                                        <% if (emailNamePII.getRequired() || !piisConfigured) {%> required <%}%>
                                        <% if
                                                (skipSignUpEnableCheck && StringUtils.isNotEmpty(emailValue)) {%>
                                       value="<%= Encode.forHtmlAttribute(emailValue)%>"
                                       disabled<%}%>>
                            </div>
                                    <%
                                        }

                                        if (callback != null) {
                                    %>
                            <input type="hidden" name="callback" value="<%=callback %>"/>
                                    <% for (int index = 0; index < missingClaimList.length; index++) {
                                        String claim = missingClaimList[index];
                                        String claimDisplayName = missingClaimDisplayName[index];
                                        if (!StringUtils
                                                .equals(claim, IdentityManagementEndpointConstants.ClaimURIs.FIRST_NAME_CLAIM)
                                                && !StringUtils
                                                .equals(claim, IdentityManagementEndpointConstants.ClaimURIs.LAST_NAME_CLAIM)
                                                && !StringUtils
                                                .equals(claim, IdentityManagementEndpointConstants.ClaimURIs.EMAIL_CLAIM)) {
                                    %>
                            <div class="required field">
                                <label for="<%=Encode.forHtmlAttribute(claim)%>" class="control-label">
                                    <%=IdentityManagementEndpointUtil.i18nBase64(recoveryResourceBundle, claimDisplayName)%>
                                </label>
                                <input type="text" name="missing-<%=Encode.forHtmlAttribute(claim)%>"
                                       id="<%=Encode.forHtmlAttribute(claim)%>" class="form-control"
                                       required="required">
                            </div>
                                    <% }
                                    }%>
                                    <%
                                        // --- Sort claims by displayOrder before rendering ---
                                        List<Claim> claimList = new ArrayList<>(Arrays.asList(claims));

                                    // Check if any claim has null displayOrder.
                                    boolean hasNullDisplayOrder = false;
                                    for (Claim claim : claims) {
                                        if (claim.getDisplayOrder() == null) {
                                            hasNullDisplayOrder = true;
                                            break;
                                        }
                                    }

                                    // Sort claims before rendering if all claims have non-null displayOrder.
                                    if (!hasNullDisplayOrder) {
                                        Collections.sort(claimList, new Comparator<Claim>() {
                                            @Override
                                            public int compare(Claim c1, Claim c2) {
                                                int d1 = Integer.parseInt(c1.getDisplayOrder());
                                                int d2 = Integer.parseInt(c2.getDisplayOrder());
                                                return Integer.compare(d1, d2);
                                            }
                                        });
                                    }

                                    claims = claimList.toArray(new Claim[0]);
                                    %>
                                    <%
                                        }
                                        List<String> missingClaims = null;
                                        if (ArrayUtils.isNotEmpty(missingClaimList)) {
                                            missingClaims = Arrays.asList(missingClaimList);
                                        }
                                        for (Claim claim : claims) {
                                            if ((CollectionUtils.isEmpty(missingClaims) || !missingClaims.contains(claim.getUri())) &&
                                                    !StringUtils.equals(claim.getUri(), IdentityManagementEndpointConstants.ClaimURIs.FIRST_NAME_CLAIM) &&
                                                    !StringUtils.equals(claim.getUri(), IdentityManagementEndpointConstants.ClaimURIs.LAST_NAME_CLAIM) &&
                                                    !StringUtils.equals(claim.getUri(), IdentityManagementEndpointConstants.ClaimURIs.EMAIL_CLAIM) &&
                                                    !StringUtils.equals(claim.getUri(), IdentityManagementEndpointConstants.ClaimURIs.CHALLENGE_QUESTION_URI_CLAIM) &&
                                                    !StringUtils.equals(claim.getUri(), IdentityManagementEndpointConstants.ClaimURIs.CHALLENGE_QUESTION_1_CLAIM) &&
                                                    !StringUtils.equals(claim.getUri(), IdentityManagementEndpointConstants.ClaimURIs.CHALLENGE_QUESTION_2_CLAIM) &&
                                                    !(claim.getReadOnly() != null ? claim.getReadOnly() : false)) {
                                                String claimURI = claim.getUri();
                                                String claimValue = request.getParameter(claimURI);
                                    %>
                            <div class="<% if (claim.getRequired()) {%> required <%}%>field sign-up-form-field"> <%-- UI customized --%>
                                <label for="country-dropdown" <% if (claim.getRequired()) {%>
                                       class="control-label" <%}%>>
                                    <%=IdentityManagementEndpointUtil.i18nBase64(recoveryResourceBundle, claim.getDisplayName())%>
                                </label>
                                <% if (claimURI.contains("claims/country")) { %>
                                <div class="field">
                                    <div class="ui fluid search selection dropdown sign-up-form-dropdown"
                                         id="country-dropdown"> <%-- UI customized --%>
                                        <input
                                                type="hidden"
                                                name="<%= Encode.forHtmlAttribute(claimURI) %>"
                                                <% if (claim.getRequired()) { %>
                                                required
                                                <% } %>
                                                <% if (skipSignUpEnableCheck && StringUtils.isNotEmpty(claimValue)) {%>
                                                value="<%= Encode.forHtmlAttribute(claimValue)%>" disabled<%}%>
                                                autocomplete="off" <%-- UI customized --%>
                                        />
                                        <i class="dropdown icon"></i>
                                        <div class="default text">Select a country</div>
                                        <div class="menu">
                                            <c:forEach items="<%=getCountryList()%>" var="country">
                                                <div class="item" data-value="${country.value}">
                                                    <i class="${country.key.toLowerCase()} flag"></i>
                                                        ${country.value}
                                                </div>
                                            </c:forEach>
                                        </div>
                                    </div>
                                </div>

                                    <%-- UI customized (start) --%>
                                <% } else if (claimURI.contains(IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "custom.claim.country.code"))) { %>
                                <div class="field">
                                    <div class="ui fluid search selection dropdown sign-up-form-dropdown"
                                         id="countryCode-dropdown"> <%-- UI customized --%>
                                        <input
                                                type="hidden"
                                                name="<%= Encode.forHtmlAttribute(claimURI) %>"
                                                <% if (claim.getRequired()) { %>
                                                required
                                                <% } %>
                                                <% if (skipSignUpEnableCheck && StringUtils.isNotEmpty(claimValue)) {%>
                                                value="<%= Encode.forHtmlAttribute(claimValue)%>" disabled<%}%>
                                                autocomplete="off"
                                        />
                                        <i class="dropdown icon"></i>
                                        <div class="default text"></div>
                                        <div class="menu">
                                            <c:forEach items="<%= getCountryListWithPhoneCodes(recoveryResourceBundle) %>" var="country">
                                                <div class="item" data-value="${country.phoneCode}"
                                                     data-code="${country.phoneCode}">
                                                    <i class="${country.isoCode.toLowerCase()} flag"></i>
                                                        ${country.name} (${country.phoneCode})
                                                </div>
                                            </c:forEach>
                                        </div>
                                    </div>
                                </div>

                                <% } else if (claimURI.contains(IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "custom.claim.organization.role"))) { %>
                                <div class="field">
                                    <div class="ui fluid search selection dropdown sign-up-form-dropdown"
                                         id="orgrole-dropdown">
                                        <input
                                                type="hidden"
                                                name="<%= Encode.forHtmlAttribute(claimURI) %>"
                                                <% if (claim.getRequired()) { %>
                                                required
                                                <% } %>
                                                <% if (skipSignUpEnableCheck && StringUtils.isNotEmpty(claimValue)) {%>
                                                value="<%= Encode.forHtmlAttribute(claimValue)%>" disabled<%}%>
                                                autocomplete="off"
                                        />
                                        <i class="dropdown icon"></i>
                                        <div class="default text">Select role</div>
                                        <div class="menu">
                                            <%
                                                renderDynamicItems(
                                                        recoveryResourceBundle,
                                                        "orgRole.",
                                                        "<div class=\"item\" data-value=\"{value}\">{value}</div>",
                                                        out
                                                );
                                            %>
                                        </div>
                                    </div>

                                    <div class="ui divider hidden custom"></div>

                                    <div class="field sign-up-form-field full"
                                         id="orgrole-other-field"
                                         style="<%= "Others".equalsIgnoreCase(claimValue) ? "" : "display:none;" %>">
                                        <label>If others, please specify your role: <span style="color:#db2828">*</span></label>
                                        <input
                                                type="text"
                                                name="orgrole_other"
                                                id="orgrole-other-input"
                                                autocomplete="off"
                                        />
                                    </div>
                                </div>
                                <% } else if (claimURI.contains(IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "custom.claim.organization.otherRole"))) { %>
                                <input
                                        type="hidden"
                                        id="orgrole-other-claim"
                                        name="<%= Encode.forHtmlAttribute(claimURI) %>"
                                        <% if (claim.getRequired()) { %>
                                        required
                                        <% } %>
                                        <% if (skipSignUpEnableCheck && StringUtils.isNotEmpty(claimValue)) {%>
                                        value="<%= Encode.forHtmlAttribute(claimValue)%>" disabled<%}%>
                                        autocomplete="off"
                                />
                                <% } else if (claimURI.contains(IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "custom.claim.organization.size"))) { %>
                                <div class="field">
                                    <div class="ui fluid search selection dropdown sign-up-form-dropdown"
                                         id="orgsize-dropdown">
                                        <input
                                                type="hidden"
                                                name="<%= Encode.forHtmlAttribute(claimURI) %>"
                                                <% if (claim.getRequired()) { %>
                                                required
                                                <% } %>
                                                <% if (skipSignUpEnableCheck && StringUtils.isNotEmpty(claimValue)) {%>
                                                value="<%= Encode.forHtmlAttribute(claimValue)%>" disabled<%}%>
                                                autocomplete="off"
                                        />
                                        <i class="dropdown icon"></i>
                                        <div class="default text">Select Organization Size</div>
                                        <div class="menu">
                                            <%
                                                renderDynamicItems(
                                                        recoveryResourceBundle,
                                                        "orgSize.",
                                                        "<div class=\"item\" data-value=\"{value}\">{value}</div>",
                                                        out
                                                );
                                            %>
                                        </div>
                                    </div>
                                </div>

                                <% } else if (claimURI.contains(IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "custom.claim.organization.purpose"))) { %>
                                <div class="field">
                                    <div class="ui fluid multiple search selection dropdown sign-up-form-dropdown-purpose"
                                         id="purpose-dropdown">
                                        <input
                                                type="hidden"
                                                name="<%= Encode.forHtmlAttribute(claimURI) %>"
                                                <% if (claim.getRequired()) { %>
                                                required
                                                <% } %>
                                                <% if (skipSignUpEnableCheck && StringUtils.isNotEmpty(claimValue)) {%>
                                                value="<%= Encode.forHtmlAttribute(claimValue)%>" disabled<%}%>
                                                autocomplete="off"
                                        />
                                        <i class="dropdown icon"></i>
                                        <div class="default text">What will you use OCEANS-X for?</div>
                                        <div class="menu">
                                            <%
                                                renderDynamicItems(
                                                        recoveryResourceBundle,
                                                        "purpose.",
                                                        "<div class=\"item\" data-value=\"{value}\">{value}</div>",
                                                        out
                                                );
                                            %>
                                        </div>
                                    </div>

                                    <div class="ui divider hidden custom"></div>

                                    <div class="field sign-up-form-field full"
                                         id="purpose-other-field"
                                         style="<%= claimValue != null && claimValue.contains("Others") ? "" : "display:none;" %>">
                                        <label>If others, please specify: <span style="color:#db2828">*</span></label>
                                        <input
                                                type="text"
                                                id="purpose-other-input"
                                                name="purpose_other"
                                                autocomplete="off"
                                        />
                                    </div>
                                </div>
                                <% } else if (claimURI.contains(IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "custom.claim.organization.otherPurpose"))) { %>
                                <input
                                        type="hidden"
                                        id="purpose-other-claim"
                                        name="<%= Encode.forHtmlAttribute(claimURI) %>"
                                        <% if (claim.getRequired()) { %>
                                        required
                                        <% } %>
                                        <% if (skipSignUpEnableCheck && StringUtils.isNotEmpty(claimValue)) {%>
                                        value="<%= Encode.forHtmlAttribute(claimValue)%>" disabled<%}%>
                                        autocomplete="off"
                                />

                                <% } else if (claimURI.contains(IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "custom.claim.terms"))) { %>
                                <input
                                        type="hidden"
                                        id="termsClaim"
                                        name="<%= Encode.forHtmlAttribute(claimURI) %>"
                                        <% if (claim.getRequired()) { %> required <% } %>
                                        <% if (skipSignUpEnableCheck && StringUtils.isNotEmpty(claimValue)) { %>
                                        value="<%= Encode.forHtmlAttribute(claimValue)%>" disabled
                                        <% } else { %>
                                        value="false"
                                        <% } %>
                                />
                                <% } else if (claimURI.contains(IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "custom.claim.externalDigitalBunkerAlias"))) { %>
                                <% } else if (claimURI.contains(IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "custom.claim.externalDPP2Alias"))) { %>
                                <% } else if (claimURI.contains(IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "identity.scKey"))) { %>
                                <% } else if (claimURI.contains(IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "identity.accDisable"))) { %>
                                <% } else if (claimURI.contains(IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "identity.accLock"))) { %>
                                    <%-- UI customized (end) --%>

                                <% } else if (claimURI.contains("claims/dob")) { %>
                                <div class="field">
                                    <div class="ui calendar" id="date_picker">
                                        <div class="ui input right icon" style="width: 100%;">
                                            <i class="calendar icon"></i>
                                            <input
                                                    type="text"
                                                    autocomplete="off"
                                                    name="<%= Encode.forHtmlAttribute(claimURI) %>"
                                                    <% if (claim.getRequired()) { %>
                                                    required
                                                    <% } %>
                                                    <% if (skipSignUpEnableCheck && StringUtils.isNotEmpty(claimValue)) {%>
                                                    value="<%= Encode.forHtmlAttribute(claimValue)%>" disabled<%}%>
                                            />
                                        </div>
                                    </div>
                                </div>
                                <% } else { %>
                                <input type="text" name="<%= Encode.forHtmlAttribute(claimURI) %>"
                                       class="form-control"
                                        <% if (claim.getValidationRegex() != null) { %>
                                       pattern="<%= Encode.forHtmlContent(claim.getValidationRegex()) %>"
                                        <% } %>
                                        <% if (claim.getRequired()) { %>
                                       required
                                        <% } %>
                                        <% if(skipSignUpEnableCheck && StringUtils.isNotEmpty(claimValue)) {%>
                                    <%-- UI customized (start) --%>
                                       value="<%= Encode.forHtmlAttribute(claimValue)%>" disabled<%}%>
                                       placeholder="<%= Encode.forHtmlAttribute(claim.getDescription()) %>"
                                       autocomplete="off">
                                    <%-- UI customized (end) --%>
                            </div>
                                    <%
                                            }
                                        }
                                    }
                                    %>
                </div>

                <% } else { %>
                <div>
                    <div class="field">
                        <label for="<%=Encode.forHtmlAttribute(username)%>" class="control-label">User Name
                        </label>
                        <input type="text" class="form-control" id="<%=Encode.forHtmlAttribute(username)%>"
                               value="<%=Encode.forHtmlAttribute(username)%>" disabled>
                    </div>
                    <%
                        for (Claim claim : claims) {
                            String claimUri = claim.getUri();
                            String claimValue = request.getParameter(claimUri);

                            if (StringUtils.isNotEmpty(claimValue)) { %>
                    <div class="field">
                        <label for="claim" class="control-label">
                            <%=IdentityManagementEndpointUtil.i18nBase64(recoveryResourceBundle, claim.getDisplayName())%>
                        </label>
                        <input type="text" class="form-control" id="claim"
                               value="<%= Encode.forHtmlAttribute(claimValue)%>" disabled>
                    </div>
                    <% }
                    }%>
                </div>
                <% } %>
                <% if (skipSignUpEnableCheck) { %>
                <div class="field">
                    <input type="hidden" name="sessionDataKey" value='<%=Encode.forHtmlAttribute
                                            (request.getParameter("sessionDataKey"))%>'/>
                </div>
                <div class="field">
                    <input type="hidden" name="policy" value='<%=Encode.forHtmlAttribute
                                            (IdentityManagementServiceUtil.getInstance().getServiceContextURL().replace("/services",
                                            "/authenticationendpoint/privacy_policy.do"))%>'/>
                </div>
                <% }

                    if (hasPurposes) {
                %>
                <div class="ui divider hidden"></div>
                <div class="ui secondary left aligned segment">
                    <p>
                                <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle,
                                            "Need.consent.for.following.purposes")%>
                        <span>
                                            <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle,
                                                    "I.consent.to.use.them")%>
                                        </span>
                                <%
                                            if (consentDisplayType == "template") {
                                        %>
                            <%--User Consents from Template--%>
                    <div class="consent-statement"></div>
                        <%--End User Consents from Template--%>
                    <% } else if (consentDisplayType == "tree") { %>
                        <%--User Consents Tree--%>
                    <div id="tree-table"></div>
                        <%--End User Consents Tree--%>
                    <%
                    } else if (consentDisplayType == "row") {
                    %>
                        <%--User Consents Row--%>
                    <div id="row-container"></div>
                        <%--End User Consents Row--%>
                    <%
                        }
                    %>
                    </p>
                </div>
                <%
                    }
                %>
                <div class="field">
                    <%
                        if (reCaptchaEnabled) {
                            String reCaptchaKey = CaptchaUtil.reCaptchaSiteKey();
                    %>
                    <div class="field">
                        <div class="g-recaptcha custom"
                             data-size="invisible"
                             data-callback="onCompleted"
                             data-action="register"
                             data-sitekey=
                                     "<%=Encode.forHtmlContent(reCaptchaKey)%>">
                        </div>
                    </div>
                    <%
                        }
                    %>
                        <%--                                    <div class="ui divider hidden"></div>--%>
                        <%--                                    <div>--%>
                        <%--                                        &lt;%&ndash;Cookie Policy&ndash;%&gt;--%>

                        <%--                                        &lt;%&ndash; UI customized (start)&ndash;%&gt;--%>
                        <%--                                        <div role="alert">--%>
                        <%--                                            <div class="sign-up-info-text">--%>
                        <%--                                            &lt;%&ndash; UI customized (end)&ndash;%&gt;--%>

                        <%--                                                <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle,--%>
                        <%--                                                        "After.signin.we.use.a.cookie.in.browser")%>--%>
                        <%--                                                <a> &lt;%&ndash; UI customized &ndash;%&gt;--%>
                        <%--&lt;%&ndash;                                                    <a href="<%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle,"Cookie.policy.URL")%>" target="policy-pane"> &lt;%&ndash; UI customized &ndash;%&gt;&ndash;%&gt;--%>
                        <%--                                                    <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle,--%>
                        <%--                                                            "Cookie.policy")%>--%>
                        <%--                                                </a>--%>
                        <%--                                                <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "For.more.details")%>--%>
                        <%--                                            </div>--%>
                        <%--                                        </div>--%>
                        <%--                                        &lt;%&ndash;End Cookie Policy&ndash;%&gt;--%>
                        <%--                                    </div>--%>
                    <div class="ui divider hidden"></div>
                    <div>
                            <%--Terms/Privacy Policy--%>
                        <div class="required field">

                                <%-- UI customized (start)--%>
                            <div class="sign-up-terms-licence">
                                <input id="termsCheckbox" type="checkbox"/>
                                <label for="termsCheckbox">
                                    <%= IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "I.confirm.that.read.and.understood")%>
                                    <a class="terms-link-1"
                                       href="<%= IdentityManagementEndpointUtil.i18n(recoveryResourceBundle,"API.terms.URL") %>"
                                       target="policy-pane">
                                        <%= IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "API.terms")%>
                                    </a>
                                    <span class="required-asterisk">*</span>
                                </label>
                            </div>
                                <%-- UI customized (end)--%>

                        </div>
                            <%--End Terms/Privacy Policy--%>
                    </div>
                    <div class="ui divider hidden custom"></div>
                        <%-- UI customized --%>
                    <div class="align-right buttons">
                        <a href="javascript:goBack()"
                           class="ui secondary button custom-sign-up-secondary cancel"> <%-- UI customized --%>
                            <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Cancel")%>
                        </a>
                        <button id="registrationSubmit"
                                class="ui primary button custom-sign-up-primary register" <%-- UI customized --%>
                                type="submit">
                            <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Register")%>
                        </button>
                    </div>
                    <div class="field">
                        <input id="isSelfRegistrationWithVerification" type="hidden"
                               name="isSelfRegistrationWithVerification"
                               value="true"/>
                        <%
                            if (!IdentityTenantUtil.isTenantQualifiedUrlsEnabled()) {
                        %>
                        <input id="tenantDomain" name="tenantDomain" type="hidden"
                               value="<%=user.getTenantDomain()%>"/>
                        <%
                            }
                        %>
                    </div>
                        <%-- UI customized --%>
                </div>
                </form>
            </div>
        </div>
        </div>
        </div>
        </div>
        </div>
        </div>
        </div>
        </div>
        </div>
        </div>
        </div>
        </div>
        </div> <%-- UI cusromized --%>
    </layout:component>
    <layout:component componentName="ProductFooter">
        <%-- product-footer --%>
        <%
            File productFooterFile = new File(getServletContext().getRealPath("extensions/product-footer.jsp"));
            if (productFooterFile.exists()) {
        %>
        <jsp:include page="extensions/product-footer.jsp"/>
        <% } else { %>
        <jsp:include page="includes/product-footer.jsp"/>
        <% } %>
    </layout:component>
</layout:main>

<%-- footer --%>
<%
    File footerFile = new File(getServletContext().getRealPath("extensions/footer.jsp"));
    if (footerFile.exists()) {
%>
<jsp:include page="extensions/footer.jsp"/>
<% } else { %>
<jsp:include page="includes/footer.jsp"/>
<% } %>


<div id="attribute_selection_validation" class="ui modal tiny">
    <div class="header">
        <h4>
            <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Consent.selection")%>
        </h4>
    </div>
    <div class="content">
        <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "You.need.consent.all.claims")%>
    </div>
    <div class="actions">
        <button type="button" class="ui primary button" data-dismiss="modal">
            <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Ok")%>
        </button>
    </div>
</div>


<div id="mandetory_pii_selection_validation" class="ui tiny modal">
    <div class="header">
        <h4>
            <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Consent.selection")%>
        </h4>
    </div>
    <div class="content">
        <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Need.to.select.all.mandatory.attributes")%>
    </div>
    <div class="actions">
        <button type="button" class="ui primary button cancel" data-dismiss="modal">
            <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Ok")%>
        </button>
    </div>
</div>

<script type="text/javascript" src="libs/handlebars.min-v4.7.7.js"></script>
<script type="text/javascript" src="libs/jstree/dist/jstree.min.js"></script>
<script type="text/javascript" src="libs/jstree/src/jstree-actions.js"></script>
<script type="text/javascript" src="js/consent_template_1.js"></script>
<script type="text/javascript" src="js/consent_template_2.js"></script>
<script type="text/javascript" src="extensions/layouts/custom/script.js"></script>
<script>
    // Initialize validation for your country code dropdown
    validateDropdownOnSubmit('register', 'countryCode-dropdown', 'Please fill out this field.');
    validateDropdownOnSubmit('register', 'orgsize-dropdown', 'Please fill out this field.');
    validateDropdownOnSubmit('register', 'orgrole-dropdown', 'Please fill out this field.');
    validateDropdownOnSubmit('register', 'purpose-dropdown', 'Please fill out this field.');
    validateDropdownOnSubmit('register', 'country-dropdown', 'Please fill out this field.');
</script>
<script type="text/javascript">
    var registrationDataKey = "registrationData";
    var $registerForm = $("#register");

    // Reloads the page if the page is loaded by going back in history.
    // Fixes issues with Firefox.
    window.addEventListener("pageshow", function (event) {
        var historyTraversal = event.persisted ||
            (typeof window.performance != "undefined" &&
                window.performance.navigation.type === 2);

        if (historyTraversal) {
            if ($registerForm) {
                $registerForm.data("submitted", false);
            }
        }
    });

    function goBack() {
        // Update the goback function to bypass the number of submission.
        if ("<%=numOfSubmission%>" == null || "<%=numOfSubmission%>" == "null") {
            window.history.back();
        } else {
            window.history.go(((parseInt("<%= numOfSubmission %>") + 1) * -1));
        }
    }

    function onCompleted() {
        $("#register").submit();
    }

    $(document).ready(function () {
        <%
            if (error){
        %>
        var registrationData = sessionStorage.getItem(registrationDataKey);
        sessionStorage.removeItem(registrationDataKey);

        if (registrationData) {
            var fields = JSON.parse(registrationData);

            if (fields.length > 0) {
                fields.forEach(function (field) {
                    if (field.name === "g-recaptcha-response") {
                        return;
                    }
                    document.getElementsByName(field.name)[0].value = field.value;
                })
            }
        }
        <%
            }
        %>

        var container;
        var allAttributes = [];
        var canSubmit;

        var agreementChk = $(".agreement-checkbox input");
        var registrationBtn = $("#registrationSubmit");
        var countryDropdown = $("#country-dropdown");
        var orgSizeDropdown = $("#orgsize-dropdown");
        <%-- UI customized --%>
        var purposeDropdown = $("#purpose-dropdown");
        <%-- UI customized --%>
        var orgRoleDropdown = $("#orgrole-dropdown");
        <%-- UI customized --%>
        var countryCodeDropdown = $("#countryCode-dropdown");
        <%-- UI customized --%>

        if (agreementChk.length > 0) {
            registrationBtn.prop("disabled", true).addClass("disabled");
        }
        agreementChk.click(function () {
            if ($(this).is(":checked")) {
                registrationBtn.prop("disabled", false).removeClass("disabled");
            } else {
                registrationBtn.prop("disabled", true).addClass("disabled");
            }
        });

        countryDropdown.dropdown('hide');
        $("> input.search", countryDropdown).attr("role", "presentation");

        <%-- UI customized (start) --%>
        orgSizeDropdown.dropdown('hide');
        $("> input.search", countryDropdown).attr("role", "presentation");

        purposeDropdown.dropdown('hide');
        $("> input.search", countryDropdown).attr("role", "presentation");

        orgRoleDropdown.dropdown('hide');
        $("> input.search", countryDropdown).attr("role", "presentation");

        countryCodeDropdown.dropdown('hide');
        $("> input.search", countryDropdown).attr("role", "presentation");
        <%-- UI customized (end) --%>

        $("#date_picker").calendar({
            type: 'date',
            formatter: {
                date: function (date, settings) {
                    var EMPTY_STRING = "";
                    var DATE_SEPARATOR = "-";
                    var STRING_ZERO = "0";
                    if (!date) return EMPTY_STRING;
                    var day = date.getDate() + EMPTY_STRING;
                    if (day.length < 2) {
                        day = STRING_ZERO + day;
                    }
                    var month = (date.getMonth() + 1) + EMPTY_STRING;
                    if (month.length < 2) {
                        month = STRING_ZERO + month;
                    }
                    var year = date.getFullYear();
                    return year + DATE_SEPARATOR + month + DATE_SEPARATOR + day;
                }
            }
        });

        $(".form-info").popup();

        $("#register").submit(function (e) {

            <%
                if (reCaptchaEnabled) {
            %>
            if (!grecaptcha.getResponse()) {
                e.preventDefault();
                grecaptcha.execute();

                return true;
            }
            <%
                }
            %>
            var unsafeCharPattern = /[<>`\"]/;
            var elements = document.getElementsByTagName("input");
            var invalidInput = false;
            var error_msg = $("#error-msg");

            for (i = 0; i < elements.length; i++) {
                if (elements[i].type === 'text' && elements[i].value != null
                    && elements[i].value.match(unsafeCharPattern) != null) {
                    error_msg.text("<%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle,
                            "For.security.following.characters.restricted")%>");
                    error_msg.show();
                    $("html, body").animate({scrollTop: error_msg.offset().top}, 'slow');
                    invalidInput = true;
                    return false;
                } else if (elements[i].type === 'text' && elements[i].required && elements[i].value.trim() === "") {
                    error_msg.text("<%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle,
                            "For.required.fields.cannot.be.empty")%>");
                    error_msg.show();
                    $("html, body").animate({scrollTop: error_msg.offset().top}, 'slow');
                    invalidInput = true;
                    return false;
                } else if (elements[i].type === "hidden" && elements[i].name === "http://wso2.org/claims/country" && elements[i].required && !elements[i].value) {
                    error_msg.text("<%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle,"For.required.fields.cannot.be.empty")%>");
                    error_msg.show();
                    $("html, body").animate({scrollTop: error_msg.offset().top}, 'slow');
                    invalidInput = true;
                    return false;
                }
            }

            if (invalidInput) {
                return false;
            }

            var firstname = $("#firstname").val();

            if (firstname && !firstname.trim()) {
                error_msg.text("<%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle,
                        "Invalid.firstname")%>");
                error_msg.show();
                $("html, body").animate({scrollTop: error_msg.offset().top}, 'slow');
                return false;
            }

            var lastname = $("#lastname").val();

            if (lastname && !lastname.trim()) {
                error_msg.text("<%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle,
                        "Invalid.lastname")%>");
                error_msg.show();
                $("html, body").animate({scrollTop: error_msg.offset().top}, 'slow');
                return false;
            }
            // Make sure the number of submission is updated.
            $("#numOfSubmission").val("<%=numOfSubmission%>");
            var password = $("#password").val();
            var password2 = $("#password2").val();

            if (password !== password2) {
                error_msg.text("<%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle,
                        "Passwords.did.not.match.please.try.again")%>");
                error_msg.show();
                $("html, body").animate({scrollTop: error_msg.offset().top}, 'slow');
                return false;
            }

            if (!$("#termsCheckbox")[0].checked) {
                error_msg.text("<%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle,
                            "Confirm.Privacy.Policy")%>");
                error_msg.show();
                $("html, body").animate({scrollTop: error_msg.offset().top}, 'slow');
                return false;
            }

            <%
            if (hasPurposes) {
            %>
            var self = this;
            var receipt;
            e.preventDefault();
            <%
            if (consentDisplayType == "template") {
            %>
            receipt = addReciptInformationFromTemplate();
            <%
            } else if (consentDisplayType == "tree") {
            %>
            receipt = addReciptInformation(container);
            <%
            } else if (consentDisplayType == "row")  {
            %>
            receipt = addReciptInformationFromRows();
            <%
            }
            %>

            $('<input />').attr('type', 'hidden')
                .attr('name', "consent")
                .attr('value', JSON.stringify(receipt))
                .appendTo('#register');
            if (canSubmit) {
                self.submit();
            }

            <%
            }
            %>

            var data = $("#register").serializeArray();
            var filteredData = data.filter(function (row) {
                return !(row.name === "password" || row.name === "password2");
            });

            sessionStorage.setItem(registrationDataKey, JSON.stringify(filteredData));

            return true;
        });

        function compareArrays(arr1, arr2) {
            return $(arr1).not(arr2).length == 0 && $(arr2).not(arr1).length == 0
        }

        String.prototype.replaceAll = function (str1, str2, ignore) {
            return this.replace(new RegExp(str1.replace(/([\/\,\!\\\^\$\{\}\[\]\(\)\.\*\+\?\|\<\>\-\&])/g, "\\$&"), (ignore ? "gi" : "g")), (typeof (str2) == "string") ? str2.replace(/\$/g, "$$$$") : str2);
        };

        Handlebars.registerHelper('grouped_each', function (every, context, options) {
            var out = "", subcontext = [], i;
            if (context && context.length > 0) {
                for (i = 0; i < context.length; i++) {
                    if (i > 0 && i % every === 0) {
                        out += options.fn(subcontext);
                        subcontext = [];
                    }
                    subcontext.push(context[i]);
                }
                out += options.fn(subcontext);
            }
            return out;
        });

        <%
        if (hasPurposes) {
            if(consentDisplayType == "template") {
                %>
        renderReceiptDetailsFromTemplate(<%=purposes%>);
        <%
            } else if (consentDisplayType == "tree") {
        %>
        renderReceiptDetails(<%=purposes%>);
        <%
            } else if (consentDisplayType == "row"){
        %>
        renderReceiptDetailsFromRows(<%=purposes%>);
        <%
            }
        }
        %>

        function renderReceiptDetails(data) {

            var treeTemplate =
                '<div id="html1">' +
                '<ul><li class="jstree-open" data-jstree=\'{"icon":"icon-book"}\'>All' +
                '<ul>' +
                '{{#purposes}}' +
                '<li data-jstree=\'{"icon":"icon-book"}\' purposeid="{{purposeId}}" mandetorypurpose={{mandatory}}>' +
                '{{purpose}}{{#if mandatory}}<span class="required_consent">*</span>{{/if}} {{#if description}}<img src="images/info.png" class="form-info" data-toggle="tooltip" data-content="{{description}}" data-placement="right"/>{{/if}}<ul>' +
                '{{#piiCategories}}' +
                '<li data-jstree=\'{"icon":"icon-user"}\' piicategoryid="{{piiCategoryId}}" mandetorypiicatergory={{mandatory}}>{{#if displayName}}{{displayName}}{{else}}{{piiCategory}}{{/if}}{{#if mandatory}}<span class="required_consent">*</span>{{/if}}</li>' +
                '</li>' +
                '{{/piiCategories}}' +
                '</ul>' +
                '{{/purposes}}' +
                '</ul></li>' +
                '</ul>' +
                '</div>';

            var tree = Handlebars.compile(treeTemplate);
            var treeRendered = tree(data);

            $("#tree-table").html(treeRendered);

            container = $("#html1").jstree({
                plugins: ["table", "sort", "checkbox", "actions"],
                checkbox: {"keep_selected_style": false},
            });

            container.bind('hover_node.jstree', function () {
                var bar = $(this).find('.jstree-wholerow-hovered');
                bar.css('height',
                    bar.parent().children('a.jstree-anchor').height() + 'px');
            });

            container.on('ready.jstree', function (event, data) {
                var $tree = $(this);
                $($tree.jstree().get_json($tree, {
                    flat: true
                }))
                    .each(function (index, value) {
                        var node = container.jstree().get_node(this.id);
                        allAttributes.push(node.id);
                    });
                container.jstree('open_all');
            });

        }

        function addReciptInformation(container) {
            // var oldReceipt = receiptData.receipts;
            var newReceipt = {};
            var services = [];
            var service = {};
            var mandatoryPiis = [];
            var selectedMandatoryPiis = [];

            var selectedNodes = container.jstree(true).get_selected('full', true);
            var undeterminedNodes = container.jstree(true).get_undetermined('full', true);
            var allTreeNodes = container.jstree(true).get_json('#', {flat: true});

            $.each(allTreeNodes, function (i, val) {
                if (typeof (val.li_attr.mandetorypiicatergory) != "undefined" &&
                    val.li_attr.mandetorypiicatergory == "true") {
                    mandatoryPiis.push(val.li_attr.piicategoryid);
                }
            });

            $.each(selectedNodes, function (i, val) {
                if (val.hasOwnProperty('li_attr')) {
                    selectedMandatoryPiis.push(selectedNodes[i].li_attr.piicategoryid);
                }
            });

            var allMandatoryPiisSelected = mandatoryPiis.every(function (val) {
                return selectedMandatoryPiis.indexOf(val) >= 0;
            });

            if (!allMandatoryPiisSelected) {
                $("#mandetory_pii_selection_validation").modal({blurring: true}).modal("show");
                canSubmit = false;
            } else {
                canSubmit = true;
            }

            if (!selectedNodes || selectedNodes.length < 1) {
                //revokeReceipt(oldReceipt.consentReceiptID);
                return;
            }
            selectedNodes = selectedNodes.concat(undeterminedNodes);
            var relationshipTree = unflatten(selectedNodes); //Build relationship tree
            var purposes = relationshipTree[0].children;
            var newPurposes = [];

            for (var i = 0; i < purposes.length; i++) {
                var purpose = purposes[i];
                var newPurpose = {};
                newPurpose["purposeId"] = purpose.li_attr.purposeid;
                newPurpose['piiCategory'] = [];
                newPurpose['purposeCategoryId'] = [<%=defaultPurposeCatId%>];

                var piiCategory = [];
                var categories = purpose.children;
                for (var j = 0; j < categories.length; j++) {
                    var category = categories[j];
                    var c = {};
                    c['piiCategoryId'] = category.li_attr.piicategoryid;
                    piiCategory.push(c);
                }
                newPurpose['piiCategory'] = piiCategory;
                newPurposes.push(newPurpose);
            }
            service['purposes'] = newPurposes;
            services.push(service);
            newReceipt['services'] = services;

            return newReceipt;
        }

        function addReciptInformationFromTemplate() {
            var newReceipt = {};
            var services = [];
            var service = {};
            var newPurposes = [];

            $('.consent-statement input[type="checkbox"], .consent-statement strong label')
                .each(function (i, element) {
                    var checked = $(element).prop('checked');
                    var isLable = $(element).is("lable");
                    var newPurpose = {};
                    var piiCategories = [];
                    var isExistingPurpose = false;

                    if (!isLable && checked) {
                        var purposeId = element.data("purposeid");

                        if (newPurposes.length != 0) {
                            for (var i = 0; i < newPurposes.length; i++) {
                                var selectedPurpose = newPurposes[i];
                                if (selectedPurpose.purposeId == purposeId) {
                                    newPurpose = selectedPurpose;
                                    piiCategories = newPurpose.piiCategory;
                                    isExistingPurpose = true;
                                }
                            }
                        }
                    }

                    var newPiiCategory = {};

                    newPurpose["purposeId"] = element.data("purposeid");
                    newPiiCategory['piiCategoryId'] = element.data("piicategoryid");
                    piiCategories.push(newPiiCategory);
                    newPurpose['piiCategory'] = piiCategories;
                    newPurpose['purposeCategoryId'] = [<%=defaultPurposeCatId%>];
                    if (!isExistingPurpose) {
                        newPurposes.push(newPurpose);
                    }
                });
            service['purposes'] = newPurposes;
            services.push(service);
            newReceipt['services'] = services;

            return newReceipt;
        }

        function addReciptInformationFromRows() {
            var newReceipt = {};
            var services = [];
            var service = {};
            var newPurposes = [];
            var mandatoryPiis = [];
            var selectedMandatoryPiis = [];

            $('#row-container input[type="checkbox"]').each(function (i, checkbox) {
                var checkboxLabel = $(checkbox).next();
                var checked = $(checkbox).prop('checked');
                var newPurpose = {};
                var piiCategories = [];
                var isExistingPurpose = false;

                if (checkboxLabel.data("mandetorypiicatergory")) {
                    mandatoryPiis.push(checkboxLabel.data("piicategoryid"));
                }

                if (checked) {
                    var purposeId = checkboxLabel.data("purposeid");
                    selectedMandatoryPiis.push(checkboxLabel.data("piicategoryid"));
                    if (newPurposes.length != 0) {
                        for (var i = 0; i < newPurposes.length; i++) {
                            var selectedPurpose = newPurposes[i];
                            if (selectedPurpose.purposeId == purposeId) {
                                newPurpose = selectedPurpose;
                                piiCategories = newPurpose.piiCategory;
                                isExistingPurpose = true;
                            }
                        }
                    }
                    var newPiiCategory = {};

                    newPurpose["purposeId"] = checkboxLabel.data("purposeid");
                    newPiiCategory['piiCategoryId'] = checkboxLabel.data("piicategoryid");
                    piiCategories.push(newPiiCategory);
                    newPurpose['piiCategory'] = piiCategories;
                    newPurpose['purposeCategoryId'] = [<%=defaultPurposeCatId%>];
                    if (!isExistingPurpose) {
                        newPurposes.push(newPurpose);
                    }
                }
            });
            service['purposes'] = newPurposes;
            services.push(service);
            newReceipt['services'] = services;

            var allMandatoryPiisSelected = mandatoryPiis.every(function (val) {
                return selectedMandatoryPiis.indexOf(val) >= 0;
            });

            if (!allMandatoryPiisSelected) {
                $("#mandetory_pii_selection_validation").modal({blurring: true}).modal("show");
                canSubmit = false;
            } else {
                canSubmit = true;
            }

            return newReceipt;
        }

        function unflatten(arr) {
            var tree = [],
                mappedArr = {},
                arrElem,
                mappedElem;

            // First map the nodes of the array to an object -> create a hash table.
            for (var i = 0, len = arr.length; i < len; i++) {
                arrElem = arr[i];
                mappedArr[arrElem.id] = arrElem;
                mappedArr[arrElem.id]['children'] = [];
            }

            for (var id in mappedArr) {
                if (mappedArr.hasOwnProperty(id)) {
                    mappedElem = mappedArr[id];
                    // If the element is not at the root level, add it to its parent array of children.
                    if (mappedElem.parent && mappedElem.parent != "#" && mappedArr[mappedElem['parent']]) {
                        mappedArr[mappedElem['parent']]['children'].push(mappedElem);
                    }
                    // If the element is at the root level, add it to first level elements array.
                    else {
                        tree.push(mappedElem);
                    }
                }
            }
            return tree;
        }

        function renderReceiptDetailsFromTemplate(receipt) {
            /*
             *   Available when consentDisplayType is set to "template"
             *   customConsentTempalte1 is from the js file which is loaded as a normal js resource
             *   also try customConsentTempalte2 located at assets/js/consent_template_2.js
             */
            var templateString = customConsentTempalte1;
            var purp, purpose, piiCategory, piiCategoryInputTemplate;
            $(receipt.purposes).each(function (i, e) {
                purp = e.purpose;
                purpose = "{{purpose:" + purp + "}}";
                var purposeInputTemplate = '<strong data-id="' + purpose + '">' + purp + '</strong>';
                templateString = templateString.replaceAll(purpose, purposeInputTemplate);
                $(e.piiCategories).each(function (i, ee) {
                    piiCategory = "{{pii:" + purp + ":" + ee.displayName + "}}";
                    var piiCategoryMin = piiCategory.replace(/\s/g, '');
                    if (ee.mandatory == true) {
                        piiCategoryInputTemplate = '<strong><label id="' + piiCategoryMin + '" data-id="' +
                            piiCategory + '" data-piiCategoryId="' + ee.piiCategoryId + '" data-purposeId="' +
                            e.purposeId + '" data-mandetoryPiiCategory="' + ee.mandatory + '">' + ee.displayName +
                            '<span class="required_consent">*</span></label></strong>';
                    } else {
                        piiCategoryInputTemplate = '<span><label for="' + piiCategoryMin + '"><input type="checkbox" id="' + piiCategoryMin + '" data-id="' +
                            piiCategory + '" data-piiCategoryId="' + ee.piiCategoryId + '" data-purposeId="' + e.purposeId + '"' +
                            'data-mandetoryPiiCategory="' + ee.mandatory + '" name="" value="">' + ee.displayName + '</label></span>';
                    }
                    templateString = templateString.replaceAll(piiCategory, piiCategoryInputTemplate);
                });
            });

            $(".consent-statement").html(templateString);
        }

        function renderReceiptDetailsFromRows(data) {
            var rowTemplate =
                '{{#purposes}}' +
                '<div class="ui bulleted list">' +
                '<div class="item"><span>{{purpose}} {{#if description}}<i id="description" class="info circle icon" data-variation="inverted" data-content="{{description}}" data-placement="right"></i>{{/if}}</span></div></div>' +
                '<div class="ui form">' +
                '{{#grouped_each 2 piiCategories}}' +
                '{{#each this }}' +
                '<div class="{{#if mandatory}}required{{/if}} field">' +
                '<div class="ui checkbox">' +
                '<input type="checkbox" name="switch" id="consent-checkbox-{{../../purposeId}}-{{piiCategoryId}}" {{#if mandatory}}required{{/if}} />' +
                '<label for="consent-checkbox-{{../../purposeId}}-{{piiCategoryId}}" data-piicategoryid="{{piiCategoryId}}" data-mandetorypiicatergory="{{mandatory}}" data-purposeid="{{../../purposeId}}">' +
                '<span>{{#if displayName}}{{displayName}}{{else}}{{piiCategory}}{{/if}}</span>' +
                '</label></div>' +
                '</div>' +
                '{{/each}}' +
                '{{/grouped_each}}' +
                '</div>' +
                '{{/purposes}}';

            var rows = Handlebars.compile(rowTemplate);
            var rowsRendered = rows(data);

            $("#row-container").html(rowsRendered);
            $("#description").popup();
        }

    });
</script>
<script>
    document.addEventListener("DOMContentLoaded", function () {

        function initOtherDropdown(config) {
            const {
                dropdownId,
                otherFieldId,
                otherInputId,
                otherClaimId,
                triggerValue,
                isMulti
            } = config;

            const dropdown = $('#' + dropdownId);
            const otherField = document.getElementById(otherFieldId);
            const otherInput = document.getElementById(otherInputId);
            const otherClaimInput = document.getElementById(otherClaimId);

            function normalizeValues(value) {
                if (!value) return [];
                if (typeof value === 'string') {
                    return value.split(',').map(v => v.trim());
                }
                return [];
            }

            function toggleOtherField(value) {
                const selectedValues = normalizeValues(value);
                const hasOther = selectedValues.includes(triggerValue);

                if (hasOther) {
                    otherField.style.display = 'block';
                    otherInput.setAttribute('required', 'required');
                    if (otherClaimInput.value === 'N/A') {
                        otherClaimInput.value = '';
                    }
                } else {
                    // Always hide and reset when "Others" is not selected
                    otherField.style.display = 'none';
                    otherInput.removeAttribute('required');
                    otherInput.value = '';
                    otherClaimInput.value = 'N/A';
                }
            }

            // Init dropdown
            dropdown.dropdown({
                onChange: function (value) {
                    toggleOtherField(value);
                },
                allowAdditions: false
            });

            // Sync visible input → hidden claim
            otherInput.addEventListener('input', function () {
                otherClaimInput.value = otherInput.value.trim() || 'N/A';
            });

            // Handle initial value (edit / reload)
            const initialValue = dropdown.dropdown('get value');
            toggleOtherField(initialValue);

            // Pre-fill input ONLY if not N/A
            if (otherClaimInput.value && otherClaimInput.value !== 'N/A') {
                otherInput.value = otherClaimInput.value;
            }
        }

        // ROLE (single-select)
        initOtherDropdown({
            dropdownId: 'orgrole-dropdown',
            otherFieldId: 'orgrole-other-field',
            otherInputId: 'orgrole-other-input',
            otherClaimId: 'orgrole-other-claim',
            triggerValue: 'Others',
            isMulti: false
        });

        // PURPOSE (multi-select)
        initOtherDropdown({
            dropdownId: 'purpose-dropdown',
            otherFieldId: 'purpose-other-field',
            otherInputId: 'purpose-other-input',
            otherClaimId: 'purpose-other-claim',
            triggerValue: 'Others',
            isMulti: true
        });
    });
</script>
<script>
    document.getElementById("termsCheckbox").addEventListener("change", function () {
        document.getElementById("termsClaim").value = this.checked ? "true" : "false";
    });
</script>
<script src="libs/addons/calendar.min.js"></script>
</body>
</html>
