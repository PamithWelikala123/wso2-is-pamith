<jsp:directive.include file="localize.jsp" />
<%@ page import="org.wso2.carbon.identity.mgt.endpoint.util.IdentityManagementEndpointUtil" %>
<%@ page import="java.io.File" %>

<jsp:directive.include file="layout-resolver.jsp"/>

<%!
    /**
     * HTML encode function to prevent XSS attacks
     */
    private String htmlEncode(String input) {
        if (input == null) {
            return "";
        }
        return input.replace("&", "&amp;")
                    .replace("<", "&lt;")
                    .replace(">", "&gt;")
                    .replace("\"", "&quot;")
                    .replace("'", "&#x27;");
    }
%>

<%-- Extract the name of the stylesheet--%>
<%
    String themeName = "default";
    String themeFileName = "";
    
    try {
        File themeDir = new File(request.getSession().getServletContext().getRealPath("/")
            + "/" + "libs/themes/" + themeName + "/");
        
        if (themeDir.exists() && themeDir.isDirectory()) {
            String[] fileNames = themeDir.list();
            
            if (fileNames != null) {
                for(String file: fileNames) {
                    if(file != null && file.endsWith("min.css") && 
                       !file.contains("..") && !file.contains("/") && !file.contains("\\") &&
                       file.matches("^[a-zA-Z0-9._-]+\\.min\\.css$")) {
                        themeFileName = file;
                        break;
                    }
                }
            }
        }
    } catch (Exception e) {
        themeFileName = "";
    }
%>

<meta http-equiv="X-UA-Compatible" content="IE=edge">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">

<link rel="icon" href="libs/themes/default/assets/images/branding/OX_Favicon.png" type="image/x-icon"/>
<% if (themeFileName != null && !themeFileName.isEmpty()) { %>
<link href="libs/themes/default/<%= htmlEncode(themeFileName) %>" rel="stylesheet">
<% } %>

<%-- Layout specific style sheet --%>
<%
    String styleFilePath = "extensions/layouts/" + layout + "/styles.css";
    if (config.getServletContext().getResource(styleFilePath) != null) {
%>
    <link rel="stylesheet" href="<%= styleFilePath %>">
<% } %>

<title><%=IdentityManagementEndpointUtil.i18n(recoveryResourceBundle, "mpa.api.marketplace")%></title>
