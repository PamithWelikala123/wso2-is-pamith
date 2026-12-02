<%@ page import="java.util.Map" %>
<%@ page import="java.util.HashMap" %>

<%-- Change the layout name to activate another layout --%>
<%
    String layout = "default";
%>

<%-- Activate the "custom" layout if exists --%>
<%
    if (config.getServletContext().getResource("extensions/layouts/custom/body.ser") != null) {
        layout = "custom";
    }
%>

<%-- Layout Resolving Part --%>
<%
    String layoutFileRelativePath;
    Map<String, Object> layoutData = new HashMap<String, Object>();

    if (!layout.equals("custom")) {
        if (layout.equals("default")) {
            layoutFileRelativePath = "includes/layouts/" + layout + "/body.ser";
        } else {
            layoutFileRelativePath = "extensions/layouts/" + layout + "/body.ser";
            if (config.getServletContext().getResource(layoutFileRelativePath) == null) {
                layout = "default";
                layoutFileRelativePath = "includes/layouts/default/body.ser";
            }
        }
    } else {
        layoutFileRelativePath = "extensions/layouts/custom/body.ser";
    }
%>
