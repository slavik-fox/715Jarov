RÁNO NA JAROVĚ – NASAZENÍ S VEŘEJNÝM ŽEBŘÍČKEM
================================================

CO JE PŘIPRAVENO
- index.html: hra s formulářem pro přezdívku a veřejným TOP 20.
- netlify/functions/leaderboard.mjs: serverová funkce pro čtení a ukládání výsledků.
- netlify.toml: směrování /api/leaderboard na Netlify Function.
- supabase/schema.sql: databázová tabulka a bezpečné SQL funkce.

DŮLEŽITÉ: Kód je připraven, ale veřejný žebříček začne fungovat až po připojení vlastního projektu Supabase a nastavení proměnných v Netlify. Přístupové klíče nejsou součástí balíčku.

1. SUPABASE
- Vytvoř projekt na https://supabase.com/.
- Otevři SQL Editor.
- Vlož celý obsah souboru supabase/schema.sql a spusť jej.
- V Project Settings -> API (případně API Keys) zkopíruj Project URL a service_role/secret serverový klíč.
- Service role klíč nikdy nevkládej do index.html ani do veřejného repozitáře.

2. NETLIFY
- Nahraj celý obsah této složky do nového GitHub repozitáře (doporučeno), nebo jej nasazuj jako složku přes Netlify.
- V Netlify otevři Site configuration -> Environment variables.
- Přidej:
  SUPABASE_URL = URL projektu Supabase
  SUPABASE_SERVICE_ROLE_KEY = serverový service_role/secret klíč
- Znovu spusť deploy, aby se proměnné načetly do funkce.

3. OVĚŘENÍ
- Otevři https://TVUJ-WEB.netlify.app/api/leaderboard .
- Při správném nastavení se vrátí JSON s polem top (zpočátku prázdným).
- Zahraj úspěšně hru, zadej přezdívku a ulož výsledek.
- Otevři žebříček na úvodní obrazovce a ověř zobrazení záznamu.

PRAVIDLA A OMEZENÍ
- Veřejně se zobrazuje přezdívka a skóre, nikoli e-mail nebo skutečné jméno.
- Prohlížeč používá náhodné ID hráče uložené v localStorage. Při smazání dat prohlížeče vznikne nové ID.
- Každé ID má jeden záznam; další výsledek aktualizuje přezdívku a skóre se nikdy nesníží.
- TOP 20 je globální pro všechny návštěvníky webu.
- Server kontroluje formát přezdívky a rozsah skóre, ale klientskou hru nelze dokonale ochránit proti podvržení výsledků. Pro soutěž s cenami by bylo nutné přidat silnější serverové ověřování.
- Není zde zatím ochrana proti automatizovanému zahlcování endpointu (rate limiting / CAPTCHA). Před veřejnou soutěží s cenami ji doporučuji doplnit.
