/**
 * i18n.js — Contrôleur multilingue côté client.
 *
 * Transposition statique (GitHub Pages) de la logique demandée par le sujet,
 * normalement implémentée par un contrôleur PHP côté serveur :
 *
 *   Ordre de priorité de détermination de la langue d'affichage :
 *     1. Paramètre GET (?lang=en)                         -> identique au sujet
 *     2. Paramètre "POST" (clic sur un bouton de langue)  -> ici : clic JS qui
 *        redirige vers l'URL équivalente dans le dossier de la langue choisie
 *     3. Variable de session déjà définie                 -> ici : localStorage
 *        (équivalent client d'une session serveur, car GitHub Pages ne peut
 *        pas maintenir d'état serveur)
 *     4. Liste des langues préférées du navigateur         -> navigator.languages
 *        (équivalent client de l'en-tête HTTP Accept-Language, illisible
 *        depuis du JS côté client pour des raisons de sécurité navigateur)
 *     5. Première langue de la liste des langues disponibles du site (fr)
 *
 * Le contenu multilingue est stocké dans /data/i18n.json (équivalent statique
 * de la base SQL / du fichier XML demandé par le sujet), indexé par
 * id de bloc puis par langue : { "home.hero_title": { "fr": "...", "en": "..." } }
 *
 * Structure du site : un dossier par langue (/fr/, /en/, /zh/), pages
 * identiques par leur nom (index.html, cv.html, projets.html), ce qui permet :
 *   - de générer les <link rel="alternate" hreflang="..."> dans le <head>
 *   - de changer de langue en restant sur la MÊME page et la MÊME ancre
 *     (ex: /fr/projets.html#tp-rdfa -> /en/projets.html#tp-rdfa)
 */

(function () {
  "use strict";

  const SUPPORTED_LANGS = ["fr", "en", "zh"];
  const DEFAULT_LANG = "fr";
  const STORAGE_KEY = "portfolio_lang"; // équivalent client de la session serveur
  const I18N_DATA_PATH_DEPTH = "../data/i18n.json"; // chemin relatif depuis /fr|en|zh/*.html

  /**
   * Déduit le dossier de langue courant à partir du chemin de l'URL.
   * Ex: /portfolio/fr/projets.html -> "fr"
   */
  function currentLangFromPath() {
    const segments = window.location.pathname.split("/").filter(Boolean);
    for (const seg of segments) {
      if (SUPPORTED_LANGS.includes(seg)) return seg;
    }
    return null;
  }

  /**
   * Étape 1 : paramètre GET ?lang=xx
   */
  function langFromGetParam() {
    const params = new URLSearchParams(window.location.search);
    const lang = params.get("lang");
    return SUPPORTED_LANGS.includes(lang) ? lang : null;
  }

  /**
   * Étape 3 : variable de "session" -> ici localStorage (persistance client)
   */
  function langFromStorage() {
    try {
      const lang = window.localStorage.getItem(STORAGE_KEY);
      return SUPPORTED_LANGS.includes(lang) ? lang : null;
    } catch (e) {
      // localStorage peut être indisponible (mode privé strict, etc.)
      return null;
    }
  }

  function saveLangToStorage(lang) {
    try {
      window.localStorage.setItem(STORAGE_KEY, lang);
    } catch (e) {
      /* ignore */
    }
  }

  /**
   * Étape 4 : langues préférées du navigateur (équivalent client d'Accept-Language)
   */
  function langFromNavigator() {
    const prefs = window.navigator.languages || [window.navigator.language] || [];
    for (const pref of prefs) {
      const short = pref.slice(0, 2).toLowerCase();
      if (SUPPORTED_LANGS.includes(short)) return short;
    }
    return null;
  }

  /**
   * Détermine la langue cible selon l'ordre de priorité du sujet,
   * UNIQUEMENT pour décider s'il faut rediriger l'utilisateur qui arrive
   * sans langue explicite dans l'URL (ex: il atterrit sur la racine du site).
   * Si l'URL contient déjà un dossier de langue valide, on le respecte
   * (c'est la langue "active" affichée, on ne la corrige pas après coup).
   */
  function resolveTargetLang() {
    return (
      langFromGetParam() ||
      langFromStorage() ||
      langFromNavigator() ||
      DEFAULT_LANG
    );
  }

  /**
   * Construit l'URL équivalente dans une autre langue, en conservant
   * le nom de page et l'ancre (#...) pour ne pas perturber la navigation.
   */
  function buildUrlForLang(targetLang) {
    const segments = window.location.pathname.split("/").filter(Boolean);
    const langIndex = segments.findIndex((s) => SUPPORTED_LANGS.includes(s));
    if (langIndex !== -1) {
      segments[langIndex] = targetLang;
    } else {
      segments.push(targetLang);
    }
    const newPath = "/" + segments.join("/");
    return newPath + window.location.hash; // conserve l'ancre
  }

  /**
   * Étape 2 (équivalent du "POST" bouton de langue) : l'utilisateur clique
   * sur un bouton -> on enregistre son choix (équivalent session) et on
   * navigue vers la page équivalente dans la langue choisie, même ancre.
   */
  function switchLang(targetLang) {
    if (!SUPPORTED_LANGS.includes(targetLang)) return;
    saveLangToStorage(targetLang);
    window.location.href = buildUrlForLang(targetLang);
  }

  /**
   * Si la page est chargée sans dossier de langue dans l'URL (ex: racine /index.html
   * à la toute première visite), redirige vers la langue résolue.
   * Si un ?lang=xx est présent mais diffère du dossier courant, on respecte aussi
   * la priorité GET en redirigeant.
   */
  function applyInitialRedirectIfNeeded() {
    const pathLang = currentLangFromPath();
    const getLang = langFromGetParam();

    if (getLang && getLang !== pathLang) {
      saveLangToStorage(getLang);
      window.location.replace(buildUrlForLang(getLang));
      return true;
    }
    if (!pathLang) {
      const target = resolveTargetLang();
      window.location.replace(buildUrlForLang(target));
      return true;
    }
    // La langue de l'URL devient la langue de session active
    saveLangToStorage(pathLang);
    return false;
  }

  /**
   * Charge le JSON de contenu et injecte le texte dans tous les éléments
   * portant un attribut data-i18n="id.du.bloc".
   * Gère aussi data-i18n-attr="title:id1;alt:id2" pour traduire des attributs.
   */
  async function loadAndApplyContent(lang) {
    const response = await fetch(I18N_DATA_PATH_DEPTH, { cache: "no-cache" });
    if (!response.ok) {
      console.error("i18n.js : impossible de charger i18n.json", response.status);
      return;
    }
    const dict = await response.json();

    document.querySelectorAll("[data-i18n]").forEach((el) => {
      const id = el.getAttribute("data-i18n");
      const entry = dict[id];
      if (!entry) {
        console.warn("i18n.js : id de bloc introuvable ->", id);
        return;
      }
      const text = entry[lang] || entry[DEFAULT_LANG] || "";
      el.textContent = text;
    });

    document.querySelectorAll("[data-i18n-attr]").forEach((el) => {
      const pairs = el.getAttribute("data-i18n-attr").split(";");
      pairs.forEach((pair) => {
        const [attrName, id] = pair.split(":").map((s) => s.trim());
        const entry = dict[id];
        if (entry && attrName) {
          el.setAttribute(attrName, entry[lang] || entry[DEFAULT_LANG] || "");
        }
      });
    });
  }

  /**
   * Met à jour les liens hreflang du <head> et les boutons de langue du
   * <body> pour qu'ils pointent vers la même page/ancre dans chaque langue.
   */
  function wireLangLinks() {
    document.querySelectorAll("[data-lang-switch]").forEach((btn) => {
      const target = btn.getAttribute("data-lang-switch");
      btn.addEventListener("click", (e) => {
        e.preventDefault();
        switchLang(target);
      });
      // Met aussi à jour le href réel pour l'accessibilité / clic droit / SEO
      btn.setAttribute("href", buildUrlForLang(target));
    });

    document.querySelectorAll("link[data-hreflang-auto]").forEach((link) => {
      const target = link.getAttribute("hreflang");
      if (SUPPORTED_LANGS.includes(target)) {
        const base = window.location.origin;
        link.setAttribute("href", base + buildUrlForLang(target));
      }
    });
  }

  function markActiveLangButton(lang) {
    document.querySelectorAll("[data-lang-switch]").forEach((btn) => {
      const isActive = btn.getAttribute("data-lang-switch") === lang;
      btn.classList.toggle("is-active", isActive);
      if (isActive) btn.setAttribute("aria-current", "true");
      else btn.removeAttribute("aria-current");
    });
  }

  function applyVideoSubtitles(lang) {
    const video = document.querySelector("video");
    if (!video) return;
    const activate = () => {
      Array.from(video.textTracks).forEach((track) => {
        track.mode = track.language === lang ? "showing" : "hidden";
      });
    };
    if (video.readyState >= 1) {
      activate();
    } else {
      video.addEventListener("loadedmetadata", activate, { once: true });
    }
  }

  async function init() {
    const redirected = applyInitialRedirectIfNeeded();
    if (redirected) return; // la page va être remplacée, inutile de continuer

    const lang = currentLangFromPath() || DEFAULT_LANG;
    document.documentElement.setAttribute("lang", lang);
    document.documentElement.setAttribute(
      "dir",
      lang === "zh" ? "ltr" : "ltr" // les 3 langues choisies sont toutes LTR ;
      // prévu en dur pour rappeler le point d'extension si une langue RTL était ajoutée
    );

    wireLangLinks();
    markActiveLangButton(lang);
    await loadAndApplyContent(lang);
    applyVideoSubtitles(lang);
  }

  document.addEventListener("DOMContentLoaded", init);

  // Exposé pour usage manuel éventuel (debug console)
  window.__i18n = { switchLang, resolveTargetLang, SUPPORTED_LANGS };
})();
