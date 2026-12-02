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

<%@ page import="org.apache.commons.lang.StringUtils" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.client.PreferenceRetrievalClient" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.client.PreferenceRetrievalClientException" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.IdentityManagementEndpointConstants" %>
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.IdentityManagementEndpointUtil" %>
<%@ page import="java.net.MalformedURLException" %>
<%@ page import="java.io.File" %>
<%@ page import="org.wso2.carbon.identity.recovery.util.Utils" %>
<%@ page import="org.owasp.encoder.Encode" %>
<%@ page import="java.util.HashMap" %>
<%@ page import="java.util.Map" %>
<%@ taglib prefix="layout" uri="org.wso2.identity.apps.taglibs.layout.controller" %>

<jsp:directive.include file="includes/localize.jsp"/>
<jsp:directive.include file="tenant-resolve.jsp"/>
<jsp:directive.include file="includes/layout-resolver.jsp"/>

<%
    boolean isEmailNotificationEnabled = false;
    boolean accountLockOnCreationEnabled = true;
    boolean accountConfirmationOnCreation = false;
    String callback = (String) request.getAttribute("callback");
    String username = request.getParameter("username");
    String userStoreDomain = request.getParameter("userstoredomain");
    String sessionDataKey = StringUtils.EMPTY;
    String fullyQualifiedUsername = username;
    boolean hasAutoLoginCookie = IdentityManagementEndpointUtil.getBooleanValue(request.getAttribute("isAutoLoginEnabled"));

    if (StringUtils.isBlank(callback)) {
        callback = IdentityManagementEndpointUtil.getUserPortalUrl(
                application.getInitParameter(IdentityManagementEndpointConstants.ConfigConstants.USER_PORTAL_URL), tenantDomain);
    }
    String confirm = (String) request.getAttribute("confirm");
    String confirmLiteReg = (String) request.getAttribute("confirmLiteReg");

    isEmailNotificationEnabled = Boolean.parseBoolean(application.getInitParameter(
            IdentityManagementEndpointConstants.ConfigConstants.ENABLE_EMAIL_NOTIFICATION));

    /**
    * For the tenant, should get if it has enabled account lock on creation and account confirmation upon creation.
    */
    if (StringUtils.isNotBlank(tenantDomain)) {
        try {
            PreferenceRetrievalClient preferenceRetrievalClient = new PreferenceRetrievalClient();
            accountLockOnCreationEnabled = preferenceRetrievalClient.checkSelfRegistrationLockOnCreation(tenantDomain);
            accountConfirmationOnCreation = preferenceRetrievalClient.checkSelfRegistrationSendConfirmationOnCreation(tenantDomain);
        } catch (PreferenceRetrievalClientException e) {
            accountLockOnCreationEnabled = true;
        }
    }

    boolean isSessionDataKeyPresent = false;
    if (StringUtils.isNotBlank(userStoreDomain)) {
        fullyQualifiedUsername = userStoreDomain + "/" + username + "@" + tenantDomain;
    }

    // Check for query params in callback URL.
    if (callback.contains("?")) {
        String queryParams = callback.substring(callback.indexOf("?") + 1);
        String[] parameterList = queryParams.split("&");
        Map<String, String> queryMap = new HashMap<>();
        for (String param : parameterList) {
            String key = param.substring(0, param.indexOf("="));
            String value = param.substring(param.indexOf("=") + 1);
            queryMap.put(key, value);
        }
        sessionDataKey = queryMap.get("sessionDataKey");
        if (StringUtils.isNotBlank(sessionDataKey)) {
            isSessionDataKeyPresent = true;
        }
    }
%>

<%-- Data for the layout from the page --%>
<%
    layoutData.put("containerSize", "medium");
%>

<!doctype html>
<html lang="en-US">
<head>
    <%
        File headerFile = new File(getServletContext().getRealPath("extensions/header.jsp"));
        if (headerFile.exists()) {
    %>
    <jsp:include page="extensions/header.jsp"/>
    <% } else { %>
    <jsp:include page="includes/header.jsp"/>
    <% } %>
</head>
<body>
    <% if (StringUtils.isNotBlank(confirmLiteReg) && confirmLiteReg.equals("true")) {
        response.sendRedirect(callback);
    } else { %>
        <layout:main layoutName="<%= layout %>" layoutFileRelativePath="<%= layoutFileRelativePath %>" data="<%= layoutData %>" >
            <layout:component componentName="ProductHeader" >

            </layout:component>
            <layout:component componentName="MainSection" >

            </layout:component>
            <layout:component componentName="ProductFooter" >

            </layout:component>
        </layout:main>

        <%-- UI customized (start) --%>
        <div class="ui tiny modal notify user-registration-completed-popup">
            <% if (StringUtils.isNotBlank(confirm) && confirm.equals("true")) {%>
            <h4>
                <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Account.ready.popup.header")%>
            </h4>
            <% } else { %>
            <h4>
                <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Information")%>
            </h4>
            <% } %>
            <div class="content popup">
                <%-- UI customized (end) --%>
                <% if (StringUtils.isNotBlank(confirm) && confirm.equals("true")) {%>
                <p><%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Successfully.confirmed")%>
                </p>
                <%
                } else {
                    if ((accountLockOnCreationEnabled || accountConfirmationOnCreation) && isEmailNotificationEnabled) {
                %>
                <%-- UI customized (start) --%>
                <svg width="72" height="79" viewBox="0 0 72 79" fill="none" xmlns="http://www.w3.org/2000/svg">
                    <path d="M6.28404 32.7369L9.78045 35.5119V31.3558C8.48609 31.51 7.29073 31.9982 6.28404 32.7369ZM42.5941 24.6399C42.5941 25.2534 42.8434 25.8123 43.2461 26.2137C43.6456 26.6152 44.2018 26.869 44.8122 26.869C45.4258 26.869 45.9819 26.6184 46.3783 26.217C46.7714 25.8187 47.0207 25.2727 47.0303 24.6689V24.6368C47.0303 21.5759 45.7934 18.8041 43.7991 16.8C41.8048 14.7959 39.0466 13.5529 36.0009 13.5529C32.9551 13.5529 30.1968 14.7926 28.2026 16.8C26.2083 18.8042 24.9714 21.576 24.9714 24.6368C24.9714 27.6976 26.2051 30.4694 28.2026 32.4735C30.1969 34.4777 32.9551 35.7206 36.0009 35.7206C37.4774 35.7206 38.8836 35.4316 40.162 34.9113L40.2196 34.8856C41.5715 34.3235 42.786 33.4981 43.8023 32.4799C44.2785 31.9981 45.0551 31.9949 45.5346 32.4735C46.014 32.952 46.0172 33.7325 45.541 34.2143C44.2977 35.4669 42.8116 36.4754 41.1624 37.1595L41.0953 37.1852C39.5196 37.8308 37.797 38.1905 36.004 38.1905C32.2838 38.1905 28.9088 36.6745 26.4705 34.224C24.0319 31.7733 22.5234 28.3849 22.5234 24.6434C22.5234 20.9049 24.032 17.5132 26.4705 15.0629C28.9091 12.6123 32.2809 11.0963 36.004 11.0963C39.7241 11.0963 43.0991 12.6156 45.5374 15.0661C47.9696 17.5103 49.4781 20.8859 49.4877 24.6113V24.6787C49.4781 25.957 48.9539 27.1165 48.1166 27.9612C47.2696 28.8156 46.0966 29.3455 44.815 29.3455C43.591 29.3455 42.4723 28.8669 41.6382 28.0865C41.3633 28.5394 41.0373 28.9569 40.6666 29.3263C39.4745 30.5306 37.8221 31.2726 36.0036 31.2726C34.1851 31.2726 32.5359 30.5307 31.3406 29.3327C30.1486 28.1347 29.4102 26.4773 29.4102 24.6467C29.4102 22.8191 30.1485 21.1586 31.3406 19.9607L31.4174 19.89C32.6031 18.7338 34.2235 18.0208 36.0037 18.0208C37.8191 18.0208 39.4682 18.7627 40.6603 19.9607C41.8492 21.1555 42.5843 22.7967 42.5971 24.6082V24.6467L42.5941 24.6399ZM38.9283 21.6979C38.1804 20.9496 37.1449 20.4806 36.0007 20.4806C34.8853 20.4806 33.8721 20.9239 33.1275 21.6433L33.0732 21.7012C32.3253 22.4527 31.8619 23.4934 31.8619 24.6431C31.8619 25.7897 32.3253 26.8336 33.0732 27.5851C33.821 28.3367 34.8566 28.8024 36.0007 28.8024C37.1417 28.8024 38.1804 28.3367 38.9283 27.5851C39.6633 26.8496 40.1235 25.8315 40.1396 24.7042V24.611C40.13 23.474 39.6698 22.4431 38.9283 21.7011V21.6979ZM12.2318 37.4583L30.564 52.0075L35.2397 48.2979C35.6968 47.935 36.3327 47.9542 36.7674 48.3075L41.4304 52.0075L59.7659 37.455V30.0711C59.7659 29.3902 60.3156 28.8377 60.9932 28.8377H61.3447C64.0709 28.8377 66.5479 29.9554 68.3408 31.7573C70.1338 33.5655 71.246 36.0515 71.246 38.7879V68.3559C71.246 71.0955 70.1338 73.5847 68.3408 75.3865C66.5479 77.1883 64.0709 78.3061 61.3447 78.3061H10.6494C7.92317 78.3061 5.44621 77.1883 3.65325 75.3865C1.86028 73.5847 0.748047 71.0955 0.748047 68.3559V38.7879C0.748047 36.0836 1.83148 33.6266 3.58616 31.828L3.65327 31.7541C5.25126 30.1482 7.3958 29.0851 9.77368 28.8731V10.3057C9.77368 7.56605 10.8859 5.07686 12.6789 3.27504L12.7524 3.20759C14.539 1.44754 16.9871 0.355469 19.6749 0.355469H52.3163C55.0425 0.355469 57.5195 1.4732 59.3124 3.27502C61.1054 5.07683 62.2176 7.56603 62.2176 10.3057V20.6254C62.2176 21.3063 61.6679 21.8587 60.9903 21.8587C60.3128 21.8587 59.7631 21.3063 59.7631 20.6254V10.3057C59.7631 8.24691 58.9257 6.37446 57.577 5.01903C56.2283 3.66368 54.3649 2.82214 52.3163 2.82214H19.6749C17.6518 2.82214 15.8141 3.63794 14.4686 4.95802L14.4111 5.01905C13.0624 6.3744 12.225 8.24693 12.225 10.3057V37.4522L12.2318 37.4583ZM62.2211 35.5087L65.7143 32.7337C64.7075 31.9982 63.5154 31.51 62.2211 31.3558V35.5087ZM67.4402 34.4938L61.8375 38.9422C61.7832 38.9935 61.7257 39.0417 61.6617 39.0835L43.4032 53.5751L67.4406 72.6499C68.2907 71.4326 68.7924 69.952 68.7924 68.3589V38.7909C68.7924 37.1979 68.2907 35.714 67.4406 34.4967L67.4402 34.4938ZM65.7143 74.4102L40.6959 54.5552L40.6896 54.552L40.664 54.5327L40.6416 54.5134L35.9978 50.8262L31.3764 54.4941L31.354 54.5134L31.306 54.5519L31.2805 54.568L6.28093 74.4107C7.5114 75.31 9.02315 75.8431 10.6531 75.8431H61.3485C62.9785 75.8431 64.4902 75.31 65.7174 74.4139L65.7143 74.4102ZM4.55522 72.6469L28.5926 53.5722L10.3242 39.074C10.2667 39.0386 10.2156 38.9969 10.1676 38.9487L4.55537 34.4939C3.7052 35.7112 3.20349 37.1918 3.20349 38.7881V68.356C3.20349 69.9491 3.70511 71.4296 4.55522 72.6469ZM59.7661 25.0995C59.7661 24.4186 60.3158 23.8661 60.9934 23.8661C61.6709 23.8661 62.2207 24.4186 62.2207 25.0995V25.289C62.2207 25.9699 61.6709 26.5223 60.9934 26.5223C60.3158 26.5223 59.7661 25.9699 59.7661 25.289V25.0995Z" fill="#0165BD"></path>
                </svg>
                <p class="email">
                    <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Confirmation.sent.to.mail")%>
                </p>
                <p class="email-description">
                    <span><%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Confirmation.sent.to.mail.description1")%></span>
                    <span><%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Confirmation.sent.to.mail.description2")%></span>
                <%-- UI customized (end) --%>
                </p>
                <% } else {%>
                <p><%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle,
                        "User.registration.completed.successfully")%>
                </p>
                <%
                        }
                    }
                %>
            </div>
            <%-- UI customized (start) --%>
            <div class="actions user-registration-complete">
                <button type="button" class="ui primary button cancel user-registration-completed-button" data-dismiss="modal">
                 <%-- UI customized (end) --%>
                    <%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "Close")%>
                </button>
            </div>
            <form id="callbackForm" name="callbackForm" method="post" action="/commonauth">
                <div>
                    <input type="hidden" name="username" value="<%=Encode.forHtmlAttribute(fullyQualifiedUsername)%>"/>
                </div>
                <div>
                    <input type="hidden" name="sessionDataKey" value="<%=Encode.forHtmlAttribute(sessionDataKey)%>"/>
                </div>
            </form>
        </div>
    <% }%>

    <%-- footer --%>
    <%
        File footerFile = new File(getServletContext().getRealPath("extensions/footer.jsp"));
        if (footerFile.exists()) {
    %>
    <jsp:include page="extensions/footer.jsp"/>
    <% } else { %>
    <jsp:include page="includes/footer.jsp"/>
    <% } %>

    <script type="application/javascript">
        $(document).ready(function () {
            $('.notify').modal({
                onHide: function () {
                    <%
                        try {
                            if (hasAutoLoginCookie && isSessionDataKeyPresent &&
                            StringUtils.isNotBlank(fullyQualifiedUsername)) {
                    %>
                    document.callbackForm.submit();
                    <%
                        } else {
                    %>
                    location.href = "<%= IdentityManagementEndpointUtil.encodeURL(callback)%>";
                    <%
                            }
                    } catch (MalformedURLException e) {
                        request.setAttribute("error", true);
                        request.setAttribute("errorMsg", "Invalid callback URL found in the request.");
                        request.getRequestDispatcher("error.jsp").forward(request, response);
                        return;
                    }
                    %>
                },
                blurring: true,
                detachable: true,
                closable: false,
                centered: true,
            }).modal("show");
        });
    </script>
</body>
</html>
