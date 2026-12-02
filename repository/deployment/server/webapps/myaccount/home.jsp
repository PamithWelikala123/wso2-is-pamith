<!--
* Copyright (c) 2022, WSO2 Inc. (http://www.wso2.org) All Rights Reserved.
*
* WSO2 Inc. licenses this file to you under the Apache License,
* Version 2.0 (the "License"); you may not use this file except
* in compliance with the License.
* You may obtain a copy of the License at
*
*     http://www.apache.org/licenses/LICENSE-2.0
*
* Unless required by applicable law or agreed to in writing,
* software distributed under the License is distributed on an
* "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
* KIND, either express or implied. See the License for the
* specific language governing permissions and limitations
* under the License.
-->

<%@ page import="static org.wso2.carbon.identity.core.util.IdentityUtil.getServerURL" %>
<%@ page import="static org.wso2.carbon.utils.multitenancy.MultitenantConstants.TENANT_AWARE_URL_PREFIX"%>
<%@ page import="static org.wso2.carbon.utils.multitenancy.MultitenantConstants.SUPER_TENANT_DOMAIN_NAME"%>

<jsp:scriptlet>
    session.setAttribute("authCode",request.getParameter("code"));
    session.setAttribute("sessionState", request.getParameter("session_state"));
    if(request.getParameter("state") != null) {session.setAttribute("state", request.getParameter("state"));}
</jsp:scriptlet>

<!DOCTYPE html>
<html>
    <head>
        <%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
        <meta charset="utf-8"/>
        <meta name="viewport" content="width=device-width, initial-scale=1, shrink-to-fit=no"/>
        <meta name="referrer" content="no-referrer" />

        <link href="/myaccount/libs/themes/default/theme.177bc98a.min.css" rel="stylesheet" type="text/css"/>
        <link href="/myaccount/static/extensions/css/style.css" rel="stylesheet" type="text/css"/>
        <link rel="shortcut icon" href="/myaccount/libs/themes/default/assets/images/branding/favicon.ico" />

        <script src="https://cdn.jsdelivr.net/npm/country-list-with-dial-code-and-flag@latest/dist/main.js"></script>
        <script src="https://code.jquery.com/jquery-3.1.1.min.js"></script>
        <script src="https://cdn.jsdelivr.net/npm/semantic-ui@2.4.2/dist/semantic.min.js"></script>

        <script>
            var contextPathGlobal = "/myaccount/";
            var serverOriginGlobal = "<%=getServerURL("", true, true)%>";
            var superTenantGlobal = "<%=SUPER_TENANT_DOMAIN_NAME%>";
            var tenantPrefixGlobal = "<%=TENANT_AWARE_URL_PREFIX%>";
        </script>

        <!-- Start of custom scripts added to the head -->
        <script
                id="head-script"
                type="text/javascript"
                src="/myaccount/static/extensions/head-script.js"
                data-page-id="home"
        ></script>
        <!-- End of custom scripts added to the head -->

        <!-- Start of custom footer script -->
        <script src="/myaccount/static/extensions/footer/footer-config.js"></script>
        <script
                id="footer-script"
                type="text/javascript"
                src="/myaccount/static/extensions/footer/footer-script.js"
                data-page-id="home"
        ></script>
        <!-- End of custom footer script -->

        <!-- Start of custom hide organization label script -->
        <script
                id="hide-organization-label"
                type="text/javascript"
                src="/myaccount/static/extensions/hide-fields.js"
                data-page-id="home"
        ></script>
        <!-- End of custom hide organization label script -->

        <!-- Start of custom profile progress bar script -->
        <script
                id="progress-bar-script"
                type="text/javascript"
                src="/myaccount/static/extensions/progress-bar.js"
                data-page-id="home"
        ></script>
        <!-- End of custom profile progress bar script -->

        <!-- Start of custom dropdown script -->
        <script
                id="dropdown-script"
                type="text/javascript"
                src="/myaccount/static/extensions/claim-dropdowns/dropdown-config.js"
                data-page-id="home"
        ></script>
        <script
                id="dropdown-script"
                type="text/javascript"
                src="/myaccount/static/extensions/claim-dropdowns/dropdown-script.js"
                data-page-id="home"
        ></script>
        <!-- End of custom dropdown script -->

        <!-- Start of custom change password form reset script -->
        <script
                id="change-password-section"
                type="text/javascript"
                src="/myaccount/static/extensions/change-password-section.js"
                data-page-id="home"
        ></script>
        <!-- End of custom change password form reset script -->

        <script defer src="/myaccount/static/js/runtime.ff3d63da.js?73f1d27ee654dc4f"></script><script defer src="/myaccount/static/js/0.97670be8.js?73f1d27ee654dc4f"></script><script defer src="/myaccount/static/js/1.a7809b91.js?73f1d27ee654dc4f"></script><script defer src="/myaccount/static/js/vendor.498ae906.js?73f1d27ee654dc4f"></script><script defer src="/myaccount/static/js/main.c6ce88ae.js?73f1d27ee654dc4f"></script></head>
    <body>
        <noscript>
            You need to enable JavaScript to run this app.
        </noscript>
        <div id="root"></div>
    </body>
</html>
