document.documentElement.lang = browser.i18n.getUILanguage();
document.querySelector('strong').textContent = browser.i18n.getMessage('enabled');
document.querySelector('p').textContent = browser.i18n.getMessage('hint');
