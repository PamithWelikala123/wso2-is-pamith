<%--
  ~ Copyright (c) 2020, WSO2 LLC. (https://www.wso2.com) All Rights Reserved.
  ~
  ~ WSO2 LLC. licenses this file to you under the Apache License,
  ~ Version 2.0 (the "License"); you may not use this file except
  ~ in compliance with the License.
  ~ You may obtain a copy of the License at
  ~
  ~ http://www.apache.org/licenses/LICENSE-2.0
  ~
  ~ Unless required by applicable law or agreed to in writing,
  ~ software distributed under the License is distributed on an
  ~ "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
  ~ KIND, either express or implied.  See the License for the
  ~ specific language governing permissions and limitations
  ~ under the License.
  --%>

<%@ page import="org.apache.commons.text.StringEscapeUtils" %>
<%@ page import="org.owasp.encoder.Encode" %>
<%@ page import="org.wso2.carbon.identity.application.authentication.endpoint.util.Constants" %>
<%@ page import="org.wso2.carbon.identity.core.util.IdentityCoreConstants" %>
<%@ page import="java.io.File" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.Arrays" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.Map" %>
<%@ page import="org.wso2.carbon.identity.application.authenticator.totp.TOTPAuthenticatorConstants" %>
<%@ page import="org.wso2.carbon.identity.application.authenticator.totp.util.TOTPUtil" %>
<%@ page import="org.wso2.carbon.identity.application.authentication.endpoint.util.AuthenticationEndpointUtil" %>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="fmt" uri="http://java.sun.com/jsp/jstl/fmt" %>
<%@ taglib prefix="layout" uri="org.wso2.identity.apps.taglibs.layout.controller" %>

<%@ include file="includes/localize.jsp" %>
<%@ include file="includes/init-url.jsp" %>
<jsp:directive.include file="includes/layout-resolver.jsp"/>

<%-- Branding Preferences --%>
<jsp:directive.include file="extensions/branding-preferences.jsp" />

<%!
    private boolean isMultiAuthAvailable(String multiOptionURI) {
        boolean isMultiAuthAvailable = true;
        if (multiOptionURI == null || multiOptionURI.equals("null")) {
            isMultiAuthAvailable = false;
        } else {
            int authenticatorIndex = multiOptionURI.indexOf("authenticators=");
            if (authenticatorIndex == -1) {
                isMultiAuthAvailable = false;
            } else {
                String authenticators = multiOptionURI.substring(authenticatorIndex + 15);
                int authLastIndex = authenticators.indexOf("&") != -1 ? authenticators.indexOf("&") : authenticators.length();
                authenticators = authenticators.substring(0, authLastIndex);
                List<String> authList = new ArrayList<>(Arrays.asList(authenticators.split("%3B")));
                if (authList.size() < 2) {
                    isMultiAuthAvailable = false;
                }
                else if (authList.size() == 2 && authList.contains("backup-code-authenticator%3ALOCAL")) {
                    isMultiAuthAvailable = false;
                }
            }
        }
        return isMultiAuthAvailable;
    }
%>

<%
    request.getSession().invalidate();
    String queryString = request.getQueryString();
    Map<String, String> idpAuthenticatorMapping = null;
    if (request.getAttribute(Constants.IDP_AUTHENTICATOR_MAP) != null) {
        idpAuthenticatorMapping = (Map<String, String>) request.getAttribute(Constants.IDP_AUTHENTICATOR_MAP);
    }

    boolean isSendVerificationCodeByEmailEnabled = TOTPUtil.isSendVerificationCodeByEmailEnabled();

    String errorMessage = AuthenticationEndpointUtil.i18n(resourceBundle,"error.retry");
    String authenticationFailed = "false";

    if (Boolean.parseBoolean(request.getParameter(Constants.AUTH_FAILURE))) {
        authenticationFailed = "true";
        boolean isErrorMessageFromErrorCodeAdded = false;
        String errorCode = request.getParameter(TOTPAuthenticatorConstants.ERROR_CODE);

        if (errorCode != null) {
            if (errorCode.equals(IdentityCoreConstants.USER_ACCOUNT_LOCKED_ERROR_CODE)) {
                String lockedReason = request.getParameter(TOTPAuthenticatorConstants.LOCKED_REASON);
                if (lockedReason != null) {
                    if (lockedReason.equals(TOTPAuthenticatorConstants.MAX_TOTP_ATTEMPTS_EXCEEDED)) {
                        errorMessage = AuthenticationEndpointUtil.i18n(resourceBundle, "error.user.account.locked.incorrect.login.attempts");
                        isErrorMessageFromErrorCodeAdded = true;
                    } else if (lockedReason.equals(TOTPAuthenticatorConstants.ADMIN_INITIATED)) {
                        errorMessage = AuthenticationEndpointUtil.i18n(resourceBundle, "error.user.account.locked.admin.initiated");
                        isErrorMessageFromErrorCodeAdded = true;
                    }
                }
            }
        }
        if (!isErrorMessageFromErrorCodeAdded && request.getParameter(Constants.AUTH_FAILURE_MSG) != null) {
            errorMessage = Encode.forHtmlAttribute(request.getParameter(Constants.AUTH_FAILURE_MSG));

                if (errorMessage.equalsIgnoreCase("authentication.fail.message") ||
                        errorMessage.equalsIgnoreCase("login.fail.message")) {
                errorMessage = AuthenticationEndpointUtil.i18n(resourceBundle,"custom.error.retry");
            }
        }
    }
%>

<%-- Data for the layout from the page --%>
<%
    layoutData.put("containerSize", "medium");
%>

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

        <script src="js/scripts.js"></script>
        <script src="/totpauthenticationendpoint/js/scripts.js"></script>
        <!--[if lt IE 9]>
        <script src="js/html5shiv.min.js"></script>
        <script src="js/respond.min.js"></script>
        <![endif]-->

        <script>
            // Handle form submission preventing double submission.
            $(document).ready(function(){
                $.fn.preventDoubleSubmission = function() {
                    $(this).on('submit',function(e){
                        var $form = $(this);
                        if ($form.data('submitted') === true) {
                            // Previously submitted - don't submit again.
                            e.preventDefault();
                            console.warn("Prevented a possible double submit event");
                        } else {
                            // Mark it so that the next submit can be ignored.
                            $form.data('submitted', true);
                            // trim value before submission
                            $('#totpInput').val($('#totpInput').val().trim());
                        }
                    });

                    return this;
                };
                $('#totpForm').preventDoubleSubmission();
            });
        </script>
        <script type="text/javascript">
            var emailLinkClicked = false;

            function generateInstruction() {
                var isEmailCodeEnabled = "<%= isSendVerificationCodeByEmailEnabled %>" === "true" ? true : false;
                var authAppCodeText = '<%=AuthenticationEndpointUtil.i18n(resourceBundle, "enter.verification.code.got.by.device")%>';
                var emailCodeText = '<%=AuthenticationEndpointUtil.i18n(resourceBundle, "enter.verification.code.got.via.email")%>';

                var text = isEmailCodeEnabled && emailLinkClicked ? emailCodeText : authAppCodeText;
                $("#instruction").empty().append(text);
            }

            $(document).ready(function() {
                generateInstruction();
            })
        </script>
    </head>

    <body class="login-portal layout totp-portal-layout">

        <% if (new File(getServletContext().getRealPath("extensions/timeout.jsp")).exists()) { %>
            <jsp:include page="extensions/timeout.jsp"/>
        <% } else { %>
            <jsp:include page="util/timeout.jsp"/>
        <% } %>

        <layout:main layoutName="<%= layout %>" layoutFileRelativePath="<%= layoutFileRelativePath %>" data="<%= layoutData %>" >
            <layout:component componentName="ProductHeader" >
                <%-- product-title --%>
                <%
                    File productTitleFile = new File(getServletContext()
                                            .getRealPath("extensions/product-title.jsp"));
                    if (productTitleFile.exists()) {
                %>
                <jsp:include page="extensions/product-title.jsp"/>
                <% } else { %>
                <jsp:include page="includes/product-title.jsp"/>
                <% } %>
            </layout:component>
            <layout:component componentName="MainSection" >
                <div class="ui segment two-factor"> <%-- UI customized --%>
                    <%-- page content --%>
                    <h2><%=AuthenticationEndpointUtil.i18n(resourceBundle, "auth.totp")%></h2>
                    <%-- UI customized --%>
                    <%
                        if ("true".equals(authenticationFailed)) {
                    %>
                            <div class="ui negative message" id="failed-msg"><%=errorMessage%></div>
                            <div class="ui divider hidden custom"></div>
                    <% } %>

                        <%-- UI customized --%>
                        <%-- page content --%>
                        <div class="ui divider hidden custom"></div>

                        <input id="username" type="hidden"
                               value='<%=Encode.forHtmlAttribute(request.getParameter("username"))%>'>

                        <%-- UI customized (start)--%>
                        <div class="segment-form auth">
                            <form action="<%=commonauthURL%>" method="post" id="totpForm" class="ui large form two-fac-auth">
                                <div class="auth-text" id="instruction"></div>
                                <svg width="72" height="72" viewBox="0 0 72 72" fill="none" xmlns="http://www.w3.org/2000/svg">
                                    <path d="M48.5472 56.6112C48.0282 56.0704 48.0437 55.2077 48.5813 54.6857C48.8362 54.4388 49.1687 54.3044 49.523 54.3044C49.8928 54.3044 50.2408 54.4513 50.4957 54.7201L51.7916 56.0705L55.3249 52.085C55.5829 51.7943 55.9496 51.6286 56.3349 51.6286C56.6674 51.6286 56.9875 51.7505 57.2361 51.9756C57.7923 52.4757 57.8421 53.3385 57.3448 53.898L52.8388 58.9775C52.5902 59.2588 52.2297 59.4245 51.8288 59.4339C51.4621 59.4339 51.1078 59.2838 50.8561 59.0181L48.5472 56.6144L48.5472 56.6112ZM72 52.8164C72 63.3945 63.4446 72 52.9283 72C46.3308 72 40.1159 68.4866 36.6569 62.8135C34.3199 64.3046 31.7561 65.6612 29.037 66.8428C28.8661 66.9178 28.6858 66.9553 28.4994 66.9553C28.3129 66.9553 28.1327 66.9178 27.9618 66.8428C19.6491 63.2293 13.0921 58.1276 8.47715 51.6947C8.42432 51.6322 8.37771 51.5665 8.34974 51.5134C7.1409 49.8098 6.05322 47.9968 5.12092 46.1275C0.59002 37.0435 -0.945154 25.606 0.558914 12.1312C0.630388 11.4935 1.14315 10.9871 1.77706 10.9277C11.3706 10.015 20.0747 6.43901 27.6484 0.300081C27.8876 0.106277 28.1891 0 28.4967 0C28.8044 0 29.1058 0.106277 29.3451 0.300081C36.9184 6.43925 45.6229 10.0123 55.2188 10.9277C55.8528 10.9871 56.3655 11.4935 56.4369 12.1312C57.3257 20.1052 57.1579 27.4169 55.9304 33.8714C65.1039 35.3406 71.9965 43.446 71.9965 52.8173L72 52.8164ZM53.8638 13.5242C44.5289 12.4396 35.995 8.93237 28.4993 3.09664C21.0037 8.92949 12.4729 12.4368 3.13476 13.5242C1.70524 27.7465 3.65063 38.9807 9.08278 47.8431C11.4414 42.1103 16.2956 37.6435 22.1911 35.771C18.4588 33.5329 16.1623 29.4881 16.1623 25.109C16.1623 18.2665 21.6969 12.6992 28.4997 12.6992C35.3023 12.6992 40.8371 18.2663 40.8371 25.109C40.8371 29.482 38.5437 33.5208 34.8207 35.7614C36.763 36.3772 38.6058 37.2774 40.3088 38.4466C43.7986 35.3426 48.2738 33.6328 52.9286 33.6328C53.0249 33.6328 53.1244 33.6328 53.2207 33.6359C54.386 27.6781 54.6036 20.9141 53.8671 13.5241L53.8638 13.5242ZM18.8723 25.109C18.8723 30.4479 23.1919 34.7932 28.5001 34.7932C33.8079 34.7932 38.1278 30.4482 38.1278 25.109C38.1278 19.7697 33.8082 15.4248 28.5001 15.4248C23.1923 15.4248 18.8723 19.7697 18.8723 25.109ZM10.9697 50.6286C15.1525 56.2458 21.0477 60.7818 28.4996 64.1107C30.964 63.0104 33.2853 61.7569 35.4048 60.3909C34.3761 57.9934 33.8541 55.4459 33.8541 52.8202C33.8541 48.2846 35.4576 43.893 38.3757 40.4329C35.4359 38.5261 32.0268 37.5227 28.4997 37.5227C20.4662 37.5227 13.2721 42.9086 10.9697 50.6326L10.9697 50.6286ZM52.9254 36.3592C43.9007 36.3592 36.5609 43.7425 36.5609 52.8196C36.5609 61.8968 43.9012 69.2801 52.9254 69.2801C61.9496 69.2801 69.2899 61.8968 69.2899 52.8196C69.2899 43.7425 61.9496 36.3592 52.9254 36.3592ZM62.1896 48.8594V62.207C62.1896 63.6636 61.0118 64.8514 59.5605 64.8514H46.2907C44.8426 64.8514 43.6617 63.6667 43.6617 62.207V48.8594C43.6617 47.4027 44.8395 46.2149 46.2907 46.2149H47.7047V43.7518C47.7047 40.8572 50.0478 38.5003 52.9255 38.5003C55.8031 38.5003 58.1463 40.8572 58.1463 43.7518V46.2149H59.5602C61.0084 46.2149 62.1896 47.3996 62.1896 48.8594ZM50.4146 46.2149H55.4397V43.7518C55.4397 42.3576 54.3116 41.2261 52.9287 41.2261C51.5427 41.2261 50.4178 42.3608 50.4178 43.7518V46.2149H50.4146ZM46.3717 48.9375V62.125H59.4823V48.9375H46.3717Z" fill="#0165BD"></path>
                                </svg>
                                <div class="field custom">
                                    <input
                                            type="text"
                                            name="token"
                                            class="login-auth-otp-field"
                                            autocomplete="off"
                                            autofocus
                                            required
                                            pattern="[0-9]{6}"
                                            inputmode="numeric"
                                            maxlength="6"
                                            oninput="this.value = this.value.replace(/[^0-9]/g, '').slice(0, 6)"
                                    />
                                </div>
                                <input id="sessionDataKey" type="hidden" name="sessionDataKey"
                                       value='<%=Encode.forHtmlAttribute(request.getParameter("sessionDataKey"))%>' />
                                <input id="multiOptionURI" type="hidden" name="multiOptionURI"
                                       value='<%=Encode.forHtmlAttribute(request.getParameter("multiOptionURI"))%>' />

                                <div class="ui divider hidden custom"></div>
                                <div class="six wide column mobile center aligned tablet right aligned computer right aligned buttons tablet no-margin-right-last-child computer no-margin-right-last-child">
                                    <button type="submit"  class="ui primary fluid large button custom-login-primary"> <%=AuthenticationEndpointUtil.i18n(resourceBundle, "authenticate")%> </button>  <%-- UI customized --%>
                                </div>
                            </form>
                        </div>
                        <%-- UI customized (end)--%>
                        <%
                            String multiOptionURI = request.getParameter("multiOptionURI");
                            if (multiOptionURI != null && AuthenticationEndpointUtil.isValidMultiOptionURI(multiOptionURI) &&
                                    isMultiAuthAvailable(multiOptionURI)) {
                        %>
                            <a class="ui primary basic button link-button" id="goBackLink"
                            href='<%=Encode.forHtmlAttribute(multiOptionURI)%>'>
                                <%=AuthenticationEndpointUtil.i18n(resourceBundle, "choose.other.option")%>
                            </a>
                        <%
                            }
                        %>
                    <%-- UI customized --%>

                    <%-- UI customized (start) --%>
                    <% if(supportEmail.equals("")) { %>
                        <div class="ui auth-sup" id="enrol-msg"><%=AuthenticationEndpointUtil.i18n(resourceBundle, "totp.enroll.message1" )%> <a href="<%=AuthenticationEndpointUtil.i18n(resourceBundle, "totp.enroll.URL" )%>">here</a></div>
                    <% } else { %>
                        <div class="ui auth-sup" id="enrol-msg"><%=AuthenticationEndpointUtil.i18n(resourceBundle, "totp.enroll.message1" )%> <a href="mailto:<%= StringEscapeUtils.escapeHtml4(supportEmail) %>"><%=AuthenticationEndpointUtil.i18n(resourceBundle, "totp.enroll.message2" )%></a></div>
                    <% } %>
                    <%-- UI customized (end) --%>
            </layout:component>
            <layout:component componentName="ProductFooter" >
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
    </body>
</html>
