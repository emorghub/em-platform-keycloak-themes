<#import "footer.ftl" as loginFooter>
<#-- ── Dynamic branding from client attributes (falls back to EnablerMinds defaults
     when missing or empty). Parenthesised so pages without a client (some error pages) don't fail. -->
<#function brandAttr key default>
  <#local v = (client.attributes[key])!''>
  <#return v?has_content?then(v, default)>
</#function>
<#assign brandName  = brandAttr('brand.name', 'EnablerMinds')>
<#assign brandColor = brandAttr('brand.primaryColor', 'rgb(253, 98, 98)')>
<#assign brandSub   = brandAttr('brand.subtitle', '')>
<#assign brandLogo  = brandAttr('brand.logoUrl', url.resourcesPath + '/img/logo.svg')>
<#-- Only accept hex / rgb() / rgba() so the attribute can't inject arbitrary CSS -->
<#if !brandColor?matches(r"#[0-9a-fA-F]{3,8}|rgba?\([0-9.,%\s]+\)")>
  <#assign brandColor = 'rgb(253, 98, 98)'>
</#if>
<#-- With a client colour, the default logo and the background are recoloured to match.
     A client's own brand.logoUrl is shown as it is. -->
<#assign isRecolored = brandColor != 'rgb(253, 98, 98)'>
<#assign tintLogo = isRecolored && !(client.attributes['brand.logoUrl'])?has_content>

<#macro registrationLayout bodyClass="" displayInfo=false displayMessage=true displayRequiredFields=false>
<!DOCTYPE html>
<html lang="${lang}"<#if realm.internationalizationEnabled> dir="${(locale.rtl)?then('rtl','ltr')}"</#if>>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="robots" content="noindex, nofollow">
  <title>${brandName} – ${msg("loginTitle",(realm.displayName!''))}</title>
  <link rel="icon" href="${url.resourcesPath}/img/favicon.ico" />
  <#if properties.stylesCommon?has_content>
    <#list properties.stylesCommon?split(' ') as style>
  <link href="${url.resourcesCommonPath}/${style}" rel="stylesheet" />
    </#list>
  </#if>
  <#if properties.styles?has_content>
    <#list properties.styles?split(' ') as style>
  <link href="${url.resourcesPath}/${style}" rel="stylesheet" />
    </#list>
  </#if>
  <style>
    :root {
      --primary:       ${brandColor};
      --primary-hover: color-mix(in srgb, ${brandColor} 85%, #000);
      --bg-url: url('${url.resourcesPath}/img/bg-pattern-em.png');
      --logo-url: url('${url.resourcesPath}/img/logo.svg');
    }
  </style>
  <#if properties.scripts?has_content>
    <#list properties.scripts?split(' ') as script>
  <script src="${url.resourcesPath}/${script}" type="text/javascript"></script>
    </#list>
  </#if>
  <script type="importmap">
    {
      "imports": {
        "rfc4648": "${url.resourcesCommonPath}/vendor/rfc4648/rfc4648.js"
      }
    }
  </script>
  <#if scripts??>
    <#list scripts as script>
  <script src="${script}" type="text/javascript"></script>
    </#list>
  </#if>
  <script type="module">
    import { startSessionPolling } from "${url.resourcesPath}/js/authChecker.js";
    startSessionPolling("${url.ssoLoginInOtherTabsUrl?no_esc}");
  </script>
  <#if authenticationSession??>
  <script type="module">
    import { checkAuthSession } from "${url.resourcesPath}/js/authChecker.js";
    checkAuthSession("${authenticationSession.authSessionIdHash}");
  </script>
  </#if>
</head>
<body class="em-body ${bodyClass}<#if isRecolored> em-recolor</#if>">
<div class="login-card">

  <#-- ── Language selector (top-right corner) ── -->
  <#if realm.internationalizationEnabled && locale.supported?size gt 1>
  <div class="locale-selector" id="em-locale">
    <button type="button" class="locale-trigger" aria-haspopup="listbox" aria-expanded="false" aria-label="${msg("languages")}" id="locale-btn">
      <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
        <circle cx="12" cy="12" r="10"/>
        <line x1="2" y1="12" x2="22" y2="12"/>
        <path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z"/>
      </svg>
      <span>${locale.current}</span>
      <svg class="chevron" width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
        <polyline points="6 9 12 15 18 9"/>
      </svg>
    </button>
    <ul class="locale-dropdown" role="listbox" aria-labelledby="locale-btn">
      <#list locale.supported as loc>
      <li role="option" <#if loc.label == locale.current>aria-selected="true"</#if>>
        <a href="${loc.url}">${loc.label}</a>
      </li>
      </#list>
    </ul>
  </div>
  </#if>

  <div class="logo">
    <#if tintLogo>
    <span class="logo-tinted" role="img" aria-label="${brandName} logo"></span>
    <#else>
    <img src="${brandLogo}" alt="${brandName} logo">
    </#if>
  </div>

  <header class="brand">
    <#if !(auth?has_content && auth.showUsername() && !auth.showResetCredentials())>
      <h1 id="kc-page-title"><#nested "header"></h1>
    <#else>
      <#nested "show-username">
      <div id="kc-username" class="attempted-username">
        <span id="kc-attempted-username">${auth.attemptedUsername}</span>
        <a id="reset-login" href="${url.loginRestartFlowUrl}" title="${msg("restartLoginTooltip")}" aria-label="${msg("restartLoginTooltip")}">
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
            <polyline points="1 4 1 10 7 10"/>
            <path d="M3.51 15a9 9 0 1 0 2.13-9.36L1 10"/>
          </svg>
        </a>
      </div>
    </#if>
    <#if displayRequiredFields>
      <p class="required-hint"><span class="required">*</span> ${msg("requiredFields")}</p>
    </#if>
  </header>

  <div id="kc-content">
    <div id="kc-content-wrapper">

      <#-- App-initiated actions should not see warning messages about the need to complete the action during login. -->
      <#if displayMessage && message?has_content && (message.type != 'warning' || !isAppInitiatedAction??)>
        <div class="alert alert-${message.type}" role="alert">
          ${kcSanitize(message.summary)?no_esc}
        </div>
      </#if>

      <#nested "form">

      <#if auth?has_content && auth.showTryAnotherWayLink()>
        <form id="kc-select-try-another-way-form" action="${url.loginAction}" method="post">
          <input type="hidden" name="tryAnotherWay" value="on"/>
          <a href="#" id="try-another-way" class="em-link"
             onclick="document.forms['kc-select-try-another-way-form'].requestSubmit();return false;">${msg("doTryAnotherWay")}</a>
        </form>
      </#if>

      <#nested "socialProviders">

      <#if displayInfo>
        <div id="kc-info" class="info-area">
          <#nested "info">
        </div>
      </#if>
    </div>
  </div>

  <@loginFooter.content/>
</div>

<script>
  (function () {
    var localeBtn = document.getElementById('locale-btn');
    if (!localeBtn) return;
    var dropdown = localeBtn.closest('.locale-selector').querySelector('.locale-dropdown');
    function setOpen(open) {
      localeBtn.setAttribute('aria-expanded', String(open));
      dropdown.classList.toggle('open', open);
    }
    localeBtn.addEventListener('click', function (e) {
      e.stopPropagation();
      setOpen(localeBtn.getAttribute('aria-expanded') !== 'true');
    });
    document.addEventListener('click', function () { setOpen(false); });
    document.addEventListener('keydown', function (e) { if (e.key === 'Escape') setOpen(false); });
  })();
</script>
</body>
</html>
</#macro>
