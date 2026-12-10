#!/usr/bin/env bash
# À lancer UNE fois par Quentin, après avoir copié sa clé Groq (console.groq.com/keys → Create API Key → Copy) :
#   ! bash /c/Users/quent/bots-continu/installer-cle-secours.sh
# Relais de la veille de bot-agents quand Gemini refuse (2026-12-10). La clé est lue dans le presse-papiers, jamais
# affichée ni écrite ailleurs qu'en secret GitHub ; un appel minuscule la teste et affiche les limites RÉELLES du
# compte (en-têtes x-ratelimit-*) ; rien n'est installé si le test échoue. Ne touche ni à continu.yml ni à la boucle.
set -euo pipefail
REPO=quentpapa-lang/bots-continu
BASE=https://api.groq.com/openai/v1
MODELE=openai/gpt-oss-120b

CLE="$(powershell.exe -NoProfile -Command Get-Clipboard | tr -d '\r\n ')"
if [ "${#CLE}" -lt 20 ]; then
  echo "Presse-papiers vide ou trop court : copie d'abord la clé Groq, puis relance."; exit 1
fi
case "$CLE" in
  gsk_*) ;;
  *) # 10/12 : deux fois, la commande copiée depuis la conversation avait remplacé la clé. Repli : fenêtre Windows
     # de saisie masquée (Get-Credential), la clé se colle dans « Mot de passe » ; rien ne s'affiche.
     echo "Pas de clé Groq dans le presse-papiers : une fenêtre Windows s'ouvre, colle la clé dans « Mot de passe »."
     CLE="$(powershell.exe -NoProfile -Command '$c = Get-Credential -UserName groq -Message "Colle ta clé Groq (gsk_...) dans Mot de passe, puis OK"; if ($c) { $c.GetNetworkCredential().Password }' | tr -d '\r\n ')" || CLE="" ;;
esac
case "$CLE" in
  gsk_*) ;;
  *) echo "Aucune clé Groq reçue (elle commence par gsk_) : rien n'est envoyé ni installé."; exit 1 ;;
esac

T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
printf 'Authorization: Bearer %s\n' "$CLE" > "$T/entete"       # dans un fichier : la clé n'apparaît pas dans la liste des processus
chmod 600 "$T/entete"
cat > "$T/corps.json" <<JSON
{"model": "$MODELE", "max_tokens": 300, "reasoning_effort": "low", "response_format": {"type": "json_object"},
 "messages": [{"role": "user", "content": "Réponds uniquement en JSON : {\"ok\": true}"}]}
JSON
code=$(curl -s -o "$T/reponse" -D "$T/entetes" -w '%{http_code}' "$BASE/chat/completions" \
  -H @"$T/entete" -H "Content-Type: application/json" --data-binary @"$T/corps.json")
echo "Test Groq ($MODELE) : HTTP $code"
lire() { grep -i "^$1:" "$T/entetes" | head -1 | cut -d: -f2 | tr -d ' \r'; }
echo "  limites du compte : $(lire x-ratelimit-limit-tokens) jetons par minute, $(lire x-ratelimit-limit-requests) requêtes par jour"
echo "  (le relais envoie ≈ 4 300 jetons + 1 500 au plus en réponse par décision, mesuré le 2026-12-10)"
if [ "$code" != "200" ]; then
  echo "Échec : rien n'est installé. Réponse :"; head -c 300 "$T/reponse"; echo; exit 1
fi

printf '%s' "$CLE" | gh secret set SECOURS_API_KEY -R "$REPO"
gh secret set SECOURS_BASE_URL -R "$REPO" -b "$BASE"
gh secret set SECOURS_MODELE -R "$REPO" -b "$MODELE"
printf ' ' | clip.exe                                            # vide le presse-papiers
echo
echo "OK — relais installé dans $REPO. Il sera lu au prochain démarrage de la boucle continue (les secrets sont lus au lancement d'une tâche)."
