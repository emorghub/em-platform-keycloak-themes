<#import "template.ftl" as layout>
<#assign clientLabel = (client.name?has_content)?then(advancedMsg(client.name), client.clientId)>
<@layout.registrationLayout bodyClass="oauth"; section>
  <#if section = "header">
    ${msg("oauthGrantTitle", clientLabel)}
  <#elseif section = "form">
    <div id="kc-oauth" class="consent">
      <#if client.attributes.logoUri??>
      <img class="consent-client-logo" src="${client.attributes.logoUri}" alt="${clientLabel}">
      </#if>
      <p class="consent-intro">${msg("oauthGrantRequest")}</p>

      <#if oauth.clientScopesRequested??>
      <ul class="consent-scopes">
        <#list oauth.clientScopesRequested as clientScope>
        <li>
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
            <polyline points="20 6 9 17 4 12"/>
          </svg>
          <span>
            ${advancedMsg(clientScope.consentScreenText)}<#if clientScope.dynamicScopeParameter??>: <b>${clientScope.dynamicScopeParameter}</b></#if>
          </span>
        </li>
        </#list>
      </ul>
      </#if>

      <#if client.attributes.policyUri?? || client.attributes.tosUri??>
      <p class="consent-legal">
        ${msg("oauthGrantInformation", clientLabel)}
        <#if client.attributes.tosUri??>
          ${msg("oauthGrantReview")}
          <a class="em-link" href="${client.attributes.tosUri}" target="_blank" rel="noopener">${msg("oauthGrantTos")}</a>
        </#if>
        <#if client.attributes.policyUri??>
          ${msg("oauthGrantReview")}
          <a class="em-link" href="${client.attributes.policyUri}" target="_blank" rel="noopener">${msg("oauthGrantPolicy")}</a>
        </#if>
      </p>
      </#if>

      <#-- Field names (code / accept / cancel) and the action URL are what Keycloak expects; don't rename them. -->
      <form class="consent-actions" action="${url.oauthAction}" method="POST">
        <input type="hidden" name="code" value="${oauth.code}">
        <#-- Accept comes first so pressing Enter accepts; CSS puts it on the right. -->
        <button class="btn-login" name="accept" value="yes" id="kc-login" type="submit">${msg("doYes")}</button>
        <button class="btn-secondary" name="cancel" value="no" id="kc-cancel" type="submit">${msg("doNo")}</button>
      </form>
    </div>
  </#if>
</@layout.registrationLayout>
