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

<%@ page isErrorPage="true" %>
<%@ page import="org.apache.commons.lang.StringUtils" %>
<%@ page import="org.wso2.carbon.identity.event.IdentityEventException" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.IdentityManagementEndpointUtil" %>
<%@ page import="org.wso2.carbon.identity.recovery.IdentityRecoveryConstants" %>
<%@ page import="org.wso2.carbon.identity.recovery.util.Utils" %>
<%@ page import="org.owasp.encoder.Encode" %>
<%@ page import="java.io.File" %>
<%@ page import="java.net.URISyntaxException" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.client.PreferenceRetrievalClient" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.client.PreferenceRetrievalClientException" %>
<%@ taglib prefix="layout" uri="org.wso2.identity.apps.taglibs.layout.controller" %>
<jsp:directive.include file="includes/localize.jsp"/>
<jsp:directive.include file="includes/layout-resolver.jsp"/>

<%
    String errorMsg = IdentityManagementEndpointUtil.getStringValue(request.getAttribute("errorMsg"));
    String errorCode = IdentityManagementEndpointUtil.getStringValue(request.getAttribute("errorCode"));
    String invalidConfirmationErrorCode = IdentityRecoveryConstants.ErrorMessages.ERROR_CODE_INVALID_CODE.getCode();
    String expiredConfirmationErrorCode = IdentityRecoveryConstants.ErrorMessages.ERROR_CODE_EXPIRED_CODE.getCode();
    String callback = request.getParameter("callback");
    if (callback == null) {
        callback = StringUtils.EMPTY;
    } else {
        callback = callback.trim();
        if (!callback.startsWith("http://") && !callback.startsWith("https://")) {
            callback = StringUtils.EMPTY;
        }
    }
    boolean isValidCallback = StringUtils.isNotBlank(callback);

    if (invalidConfirmationErrorCode.equals(errorCode)) {
        String tenantDomain = StringUtils.EMPTY;
        if (StringUtils.isNotBlank(request.getParameter("tenantdomain"))){
            tenantDomain = request.getParameter("tenantdomain").trim();
        } else if (StringUtils.isNotBlank(request.getParameter("tenantDomain"))){
            tenantDomain = request.getParameter("tenantDomain").trim();
        }

        boolean isValidCallBackURL = false;
        try {
            if (StringUtils.isNotBlank(callback)) {
                PreferenceRetrievalClient preferenceRetrievalClient = new PreferenceRetrievalClient();
                isValidCallBackURL = preferenceRetrievalClient.checkIfRecoveryCallbackURLValid(tenantDomain, callback);
            }
        } catch (PreferenceRetrievalClientException e) {
            request.setAttribute("error", true);
            request.setAttribute("errorMsg", IdentityManagementEndpointUtil
                .i18n(recoveryResourceBundle, "something.went.wrong.contact.admin"));
            IdentityManagementEndpointUtil.addErrorInformation(request, e);
            request.getRequestDispatcher("error.jsp").forward(request, response);
            return;
        }

        if (StringUtils.isNotBlank(callback) && !isValidCallBackURL) {
            isValidCallback = false;
        }
    }

    try {
        IdentityManagementEndpointUtil.getURLEncodedCallback(callback);
    } catch (URISyntaxException e) {
        isValidCallback = false;
    }
    if (StringUtils.isBlank(errorMsg)) {
        errorMsg = IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Server.failed.to.respond");
    }
%>

<%-- Data for the layout from the page --%>
<%
    layoutData.put("containerSize", "large");
%>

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
</head>
<body class="login-portal layout recovery-layout">
    <layout:main layoutName="<%= layout %>" layoutFileRelativePath="<%= layoutFileRelativePath %>" data="<%= layoutData %>" >
        <layout:component componentName="ProductHeader" >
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
        <layout:component componentName="MainSection" >
            <%-- UI customized (start)--%>
            <%
                if (errorMsg.
                        contains(IdentityManagementEndpointUtil
                                .i18n(recoveryResourceBundle,"Password.recovery.error.message.backend.response1")) ||
                        errorMsg
                                .contains(IdentityManagementEndpointUtil
                                        .i18n(recoveryResourceBundle,"Password.recovery.error.message.backend.response2"))) {
            %>
                <div class="ui tiny modal notify password-reset-popup">
                    <h4>
                        <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "password.reset.popup.header")%>
                    </h4>
                    <div class="email-send-popup-icon">
                        <svg width="72" height="79" viewBox="0 0 72 79" fill="none" xmlns="http://www.w3.org/2000/svg">
                            <path d="M6.28404 32.7369L9.78045 35.5119V31.3558C8.48609 31.51 7.29073 31.9982 6.28404 32.7369ZM42.5941 24.6399C42.5941 25.2534 42.8434 25.8123 43.2461 26.2137C43.6456 26.6152 44.2018 26.869 44.8122 26.869C45.4258 26.869 45.9819 26.6184 46.3783 26.217C46.7714 25.8187 47.0207 25.2727 47.0303 24.6689V24.6368C47.0303 21.5759 45.7934 18.8041 43.7991 16.8C41.8048 14.7959 39.0466 13.5529 36.0009 13.5529C32.9551 13.5529 30.1968 14.7926 28.2026 16.8C26.2083 18.8042 24.9714 21.576 24.9714 24.6368C24.9714 27.6976 26.2051 30.4694 28.2026 32.4735C30.1969 34.4777 32.9551 35.7206 36.0009 35.7206C37.4774 35.7206 38.8836 35.4316 40.162 34.9113L40.2196 34.8856C41.5715 34.3235 42.786 33.4981 43.8023 32.4799C44.2785 31.9981 45.0551 31.9949 45.5346 32.4735C46.014 32.952 46.0172 33.7325 45.541 34.2143C44.2977 35.4669 42.8116 36.4754 41.1624 37.1595L41.0953 37.1852C39.5196 37.8308 37.797 38.1905 36.004 38.1905C32.2838 38.1905 28.9088 36.6745 26.4705 34.224C24.0319 31.7733 22.5234 28.3849 22.5234 24.6434C22.5234 20.9049 24.032 17.5132 26.4705 15.0629C28.9091 12.6123 32.2809 11.0963 36.004 11.0963C39.7241 11.0963 43.0991 12.6156 45.5374 15.0661C47.9696 17.5103 49.4781 20.8859 49.4877 24.6113V24.6787C49.4781 25.957 48.9539 27.1165 48.1166 27.9612C47.2696 28.8156 46.0966 29.3455 44.815 29.3455C43.591 29.3455 42.4723 28.8669 41.6382 28.0865C41.3633 28.5394 41.0373 28.9569 40.6666 29.3263C39.4745 30.5306 37.8221 31.2726 36.0036 31.2726C34.1851 31.2726 32.5359 30.5307 31.3406 29.3327C30.1486 28.1347 29.4102 26.4773 29.4102 24.6467C29.4102 22.8191 30.1485 21.1586 31.3406 19.9607L31.4174 19.89C32.6031 18.7338 34.2235 18.0208 36.0037 18.0208C37.8191 18.0208 39.4682 18.7627 40.6603 19.9607C41.8492 21.1555 42.5843 22.7967 42.5971 24.6082V24.6467L42.5941 24.6399ZM38.9283 21.6979C38.1804 20.9496 37.1449 20.4806 36.0007 20.4806C34.8853 20.4806 33.8721 20.9239 33.1275 21.6433L33.0732 21.7012C32.3253 22.4527 31.8619 23.4934 31.8619 24.6431C31.8619 25.7897 32.3253 26.8336 33.0732 27.5851C33.821 28.3367 34.8566 28.8024 36.0007 28.8024C37.1417 28.8024 38.1804 28.3367 38.9283 27.5851C39.6633 26.8496 40.1235 25.8315 40.1396 24.7042V24.611C40.13 23.474 39.6698 22.4431 38.9283 21.7011V21.6979ZM12.2318 37.4583L30.564 52.0075L35.2397 48.2979C35.6968 47.935 36.3327 47.9542 36.7674 48.3075L41.4304 52.0075L59.7659 37.455V30.0711C59.7659 29.3902 60.3156 28.8377 60.9932 28.8377H61.3447C64.0709 28.8377 66.5479 29.9554 68.3408 31.7573C70.1338 33.5655 71.246 36.0515 71.246 38.7879V68.3559C71.246 71.0955 70.1338 73.5847 68.3408 75.3865C66.5479 77.1883 64.0709 78.3061 61.3447 78.3061H10.6494C7.92317 78.3061 5.44621 77.1883 3.65325 75.3865C1.86028 73.5847 0.748047 71.0955 0.748047 68.3559V38.7879C0.748047 36.0836 1.83148 33.6266 3.58616 31.828L3.65327 31.7541C5.25126 30.1482 7.3958 29.0851 9.77368 28.8731V10.3057C9.77368 7.56605 10.8859 5.07686 12.6789 3.27504L12.7524 3.20759C14.539 1.44754 16.9871 0.355469 19.6749 0.355469H52.3163C55.0425 0.355469 57.5195 1.4732 59.3124 3.27502C61.1054 5.07683 62.2176 7.56603 62.2176 10.3057V20.6254C62.2176 21.3063 61.6679 21.8587 60.9903 21.8587C60.3128 21.8587 59.7631 21.3063 59.7631 20.6254V10.3057C59.7631 8.24691 58.9257 6.37446 57.577 5.01903C56.2283 3.66368 54.3649 2.82214 52.3163 2.82214H19.6749C17.6518 2.82214 15.8141 3.63794 14.4686 4.95802L14.4111 5.01905C13.0624 6.3744 12.225 8.24693 12.225 10.3057V37.4522L12.2318 37.4583ZM62.2211 35.5087L65.7143 32.7337C64.7075 31.9982 63.5154 31.51 62.2211 31.3558V35.5087ZM67.4402 34.4938L61.8375 38.9422C61.7832 38.9935 61.7257 39.0417 61.6617 39.0835L43.4032 53.5751L67.4406 72.6499C68.2907 71.4326 68.7924 69.952 68.7924 68.3589V38.7909C68.7924 37.1979 68.2907 35.714 67.4406 34.4967L67.4402 34.4938ZM65.7143 74.4102L40.6959 54.5552L40.6896 54.552L40.664 54.5327L40.6416 54.5134L35.9978 50.8262L31.3764 54.4941L31.354 54.5134L31.306 54.5519L31.2805 54.568L6.28093 74.4107C7.5114 75.31 9.02315 75.8431 10.6531 75.8431H61.3485C62.9785 75.8431 64.4902 75.31 65.7174 74.4139L65.7143 74.4102ZM4.55522 72.6469L28.5926 53.5722L10.3242 39.074C10.2667 39.0386 10.2156 38.9969 10.1676 38.9487L4.55537 34.4939C3.7052 35.7112 3.20349 37.1918 3.20349 38.7881V68.356C3.20349 69.9491 3.70511 71.4296 4.55522 72.6469ZM59.7661 25.0995C59.7661 24.4186 60.3158 23.8661 60.9934 23.8661C61.6709 23.8661 62.2207 24.4186 62.2207 25.0995V25.289C62.2207 25.9699 61.6709 26.5223 60.9934 26.5223C60.3158 26.5223 59.7661 25.9699 59.7661 25.289V25.0995Z" fill="#0165BD"></path>
                        </svg>
                    </div>
                    <p>
                        <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Password.recovery.information.sent.to.the.email.registered.with.account")%>
                    </p>

                    <div class="ui divider hidden custom"></div>
                    <a class="ui primary button custom-sign-up-primary hyperlink" href="<%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle,"Marketplace.URL")%>">
                        Go to API Catalogue
                    </a>
                </div>
            <%
                } else {
            %>
            <%-- UI customized (end)--%>
                <div class="ui segment sign-up-form"> <%-- UI customized --%>
                    <div class="segment-form">
                        <div class="ui visible negative message" id="server-error-code">
                            <div class="header"><%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "error")%>!</div>
                            <%
                                if (IdentityRecoveryConstants.ErrorMessages.ERROR_CODE_INVALID_CODE.getCode()
                                        .equals(errorCode)) {
                            %>
                            <p><%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Invalid.reset.link")%></p>
                            <%
                                } else if (errorMsg != null && errorMsg.contains("Expired Code")) {
                            %>
                            <p><%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Invalid.reset.link")%></p>
                            <%
                                } else {
                            %>
                            <p><%=IdentityManagementEndpointUtil.i18nBase64(recoveryResourceBundle, errorMsg)%></p>
                            <%
                                }
                            %>
                        </div>

                        <%-- UI customized (start)--%>
                        <%
                            if (IdentityRecoveryConstants.ErrorMessages.ERROR_CODE_INVALID_CODE.getCode()
                                    .equals(errorCode)) {
                            } else if (errorMsg != null && errorMsg.contains("Expired Code")) {
                            } else {
                        %>
                        <div id="action-buttons" class="buttons">
                            <a id = "go-back-button" href="javascript:goBack()" class="ui primary button custom-sign-up-primary go-back"> <%-- UI customized --%>
                                <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Go back")%>
                            </a>
                        </div>
                        <%
                            }
                        %>
                        <%-- UI customized (end)--%>
                    </div>
                </div>
            <% } %> <%-- UI customized --%>
        </layout:component>
        <layout:component componentName="ProductFooter" >
            <%-- product-footer --%>
            <%
                File productFooterFile = new File(getServletContext().getRealPath("extensions/product-footer.jsp"));
                if (productFooterFile.exists()) {
            %>
                <jsp:include page="extensions/product-footer.jsp" />
            <% } else { %>
                <jsp:include page="includes/product-footer.jsp" />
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

    <script>
        $(document).ready(function () {
            // Checks if the `callback` URL param is present, and if not, hides the `Go Back` button.
            if (<%=StringUtils.isEmpty(callback)%>) {
                $("#action-buttons").hide();
            }
            if (!<%=isValidCallback%>) {
                $("#go-back-button").addClass("disabled");
                $("#action-buttons").attr("title", "Request has an invalid callback URL.");
            }
        });

        <% if (isValidCallback) { %>
        function goBack() {

            var errorCodeFromParams = "<%=Encode.forJavaScript(StringUtils.defaultString(errorCode))%>";
            var invalidConfirmationErrorCode = "<%=Encode.forJavaScript(invalidConfirmationErrorCode)%>";
            var expiredConfirmationErrorCode = "<%=Encode.forJavaScript(expiredConfirmationErrorCode)%>";

            // Check if the error is related to the confirmation code being invalid or expired.
            // If so, navigate the users to the URL defined in `callback` URL param.
            if (errorCodeFromParams === invalidConfirmationErrorCode || errorCodeFromParams === expiredConfirmationErrorCode) {
                window.location.href = "<%=Encode.forHtmlAttribute(callback)%>";

                return;
            }

            window.history.back();
        }
        <% } %>
    </script>

    <script type="application/javascript">
        $(document).ready(function () {
            $(".notify").modal({
                blurring: true,
                closable: false,
                onHide: function () {
                    <%
                    try {
                        if (callback != null) {
                    %>
                    location.href = "<%= IdentityManagementEndpointUtil.getURLEncodedCallback(callback)%>";
                    <%
                    }
                    } catch (URISyntaxException e) {
                        request.setAttribute("error", true);
                        request.setAttribute("errorMsg", "Invalid callback URL found in the request.");
                        request.getRequestDispatcher("error.jsp").forward(request, response);
                        return;
                    }
                    %>
                }
            }).modal("show");
        });
    </script>
</body>
</html>
