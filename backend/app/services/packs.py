"""Signed local-rule packs — the 'AI with receipts' grounding data.

Each pack is a set of fact records, the whole payload Ed25519-signed by the
backend. The on-device LLM only answers from facts whose signature verifies,
and shows a "✓ Verified: source" badge. The public key is exposed so the app
(and offline verifier) can check signatures without the backend.
"""
from __future__ import annotations

import base64
import json
from pathlib import Path

from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import (
    Ed25519PrivateKey,
    Ed25519PublicKey,
)

from app.config import settings

_KEY_PATH = Path(settings.pack_signing_key_path)


def _load_or_create_key() -> Ed25519PrivateKey:
    if _KEY_PATH.exists():
        return serialization.load_pem_private_key(_KEY_PATH.read_bytes(), password=None)
    key = Ed25519PrivateKey.generate()
    _KEY_PATH.write_bytes(
        key.private_bytes(
            encoding=serialization.Encoding.PEM,
            format=serialization.PrivateFormat.PKCS8,
            encryption_algorithm=serialization.NoEncryption(),
        )
    )
    return key


_private_key = _load_or_create_key()
_public_key: Ed25519PublicKey = _private_key.public_key()


def public_key_b64() -> str:
    raw = _public_key.public_bytes(
        encoding=serialization.Encoding.Raw,
        format=serialization.PublicFormat.Raw,
    )
    return base64.b64encode(raw).decode()


def sign_pack(payload: dict) -> str:
    """Returns a base64 bundle: {payload, signature, pubkey}."""
    canonical = json.dumps(payload, sort_keys=True, separators=(",", ":")).encode()
    signature = _private_key.sign(canonical)
    bundle = {
        "payload": payload,
        "signature": base64.b64encode(signature).decode(),
        "pubkey": public_key_b64(),
        "alg": "Ed25519",
    }
    return base64.b64encode(json.dumps(bundle).encode()).decode()


def verify_bundle(signed_blob: str) -> bool:
    try:
        bundle = json.loads(base64.b64decode(signed_blob))
        canonical = json.dumps(
            bundle["payload"], sort_keys=True, separators=(",", ":")
        ).encode()
        _public_key.verify(base64.b64decode(bundle["signature"]), canonical)
        return True
    except Exception:
        return False


def decode_bundle(signed_blob: str) -> dict:
    return json.loads(base64.b64decode(signed_blob))


# Sample grounding data — in production the Pack Builder pulls these from
# travel advisories / data.gov.in / municipal rules and normalizes them.
def _f(q: str, a: str, source: str) -> dict:
    return {"q": q, "a": a, "source": source}


SAMPLE_PACKS: list[dict] = [
    {
        "name": "India — guest registration & ID",
        "source": "Foreigners Act / Bureau of Immigration",
        "country": "India",
        "facts": [
            _f("Do hotels in India need my ID?",
               "Yes. Hotels record a government photo ID (Aadhaar, passport, etc.) at check-in. For foreign guests they file Form C with the FRRO. They should not retain unnecessary copies.",
               "Foreigners Act 1946 / FRRO Form C"),
            _f("Do I need to register as a foreigner in India?",
               "Foreign nationals staying longer than 180 days on a long-term visa must register with the FRRO/FRO within 14 days of arrival, online via the e-FRRO portal.",
               "Bureau of Immigration, India"),
            _f("Is Aadhaar mandatory to check into a hotel in India?",
               "No. Any valid government photo ID works for Indian citizens; foreigners use their passport and visa. Aadhaar cannot be forced.",
               "UIDAI guidance"),
            _f("Can I be denied a hotel room for not giving Aadhaar?",
               "No. Hotels must accept any valid government ID; insisting only on Aadhaar is not permitted.",
               "UIDAI / MHA"),
        ],
    },
    {
        "name": "India — driving & road rules",
        "source": "Motor Vehicles Act 1988",
        "country": "India",
        "facts": [
            _f("Which side of the road does India drive on?",
               "India drives on the LEFT; overtake on the right.",
               "Motor Vehicles Act 1988"),
            _f("Can I drive in India with a foreign licence?",
               "Yes, with a valid International Driving Permit (IDP) carried alongside your national licence.",
               "Motor Vehicles Act 1988"),
            _f("Is a helmet mandatory in India?",
               "Yes. Helmets are mandatory for the rider and pillion on two-wheelers in almost all states.",
               "MV Act Sec. 129"),
            _f("Is using a phone while driving illegal in India?",
               "Yes. Handheld phone use while driving is an offence; only navigation hands-free is allowed.",
               "MV (Amendment) Act 2019"),
            _f("Can I turn on a red light in India?",
               "No, unless a 'free left' sign is posted. Otherwise you must wait for green.",
               "MV Act / local traffic police"),
        ],
    },
    {
        "name": "India — alcohol & public conduct",
        "source": "State Excise & Prohibition laws",
        "country": "India",
        "facts": [
            _f("What is the legal drinking age in India?",
               "It varies by state: 18 in Goa, Sikkim and Puducherry; 21 in most states; 25 in Maharashtra and parts of Delhi.",
               "State Excise rules"),
            _f("Is alcohol banned anywhere in India?",
               "Yes. Gujarat, Bihar, Nagaland, Lakshadweep and Mizoram prohibit alcohol. In Gujarat tourists need a liquor permit.",
               "State Prohibition laws"),
            _f("Can I drink alcohol on a Goa beach?",
               "No. Drinking in open public spaces and beaches in Goa is banned and fined.",
               "Goa Tourist Places (Protection) Act"),
            _f("Is smoking allowed in public in India?",
               "Smoking in public places is banned; only designated smoking areas are allowed.",
               "COTPA 2003"),
            _f("What is the emergency number in India?",
               "Dial 112 — the single all-in-one emergency helpline for police, fire and ambulance.",
               "ERSS-112"),
        ],
    },
    {
        "name": "France — registration, driving & etiquette",
        "source": "France Ministry of Interior",
        "city": "Paris",
        "country": "France",
        "facts": [
            _f("Can a hotel keep a photocopy of my passport in France?",
               "No. Hotels must verify identity but cannot retain a copy; doing so breaches GDPR data-minimization.",
               "AEPD/CNIL guidance 2025"),
            _f("Can I turn right on a red light in France?",
               "No. France does not allow turning on a red light unless a flashing amber arrow is present.",
               "Code de la route, Art. R412-30"),
            _f("What is the legal drinking age in France?",
               "18 for all alcohol, including beer and wine.",
               "Code de la santé publique"),
            _f("What is priorité à droite in France?",
               "At unmarked junctions you must give way to traffic coming from your right.",
               "Code de la route"),
            _f("What is the emergency number in France?",
               "112 (EU-wide), or 17 police, 15 medical, 18 fire.",
               "Service-Public.fr"),
        ],
    },
    {
        "name": "Spain — registration & public conduct",
        "source": "Spain AEPD + DGT",
        "city": "Barcelona",
        "country": "Spain",
        "facts": [
            _f("Must I hand over my ID to the hotel in Spain?",
               "Identity must be verified but copies are prohibited; Spanish hotels have been fined for storing passport scans.",
               "AEPD ruling 2025"),
            _f("Can I drink alcohol in the street in Spain?",
               "Street drinking (botellón) is banned in many cities and carries fines.",
               "Ley de Seguridad Ciudadana"),
            _f("What is the drinking age in Spain?",
               "18 across all regions.",
               "Spanish law"),
        ],
    },
    {
        "name": "Germany — registration & daily life",
        "source": "Bundesmeldegesetz / StVO",
        "country": "Germany",
        "facts": [
            _f("Do I need to register my address in Germany?",
               "Residents must register (Anmeldung) at the Bürgeramt within 14 days. Short-stay tourists in hotels are exempt.",
               "Bundesmeldegesetz"),
            _f("Is there a speed limit on the German Autobahn?",
               "Many stretches have no fixed limit (130 km/h advisory), but posted limits apply in marked zones and roadworks.",
               "StVO"),
            _f("Can I be noisy on a Sunday in Germany?",
               "Sundays and public holidays are 'Ruhezeit' (quiet time) — avoid loud activities; most shops are closed.",
               "German rest-day rules"),
            _f("Is jaywalking illegal in Germany?",
               "Yes. Crossing against a red pedestrian light is fined, even with no traffic.",
               "StVO"),
            _f("What is Pfand in Germany?",
               "A refundable deposit on most bottles and cans, returned at machines in supermarkets.",
               "Verpackungsgesetz"),
        ],
    },
    {
        "name": "Japan — etiquette & driving",
        "source": "JNTO / Japan Police",
        "country": "Japan",
        "facts": [
            _f("Should I tip in Japan?",
               "No. Tipping is not customary in Japan and can cause confusion or offence.",
               "JNTO"),
            _f("Can I drive in Japan on a foreign licence?",
               "Only with a 1949 Geneva Convention IDP, or an official Japanese translation of your licence for certain countries.",
               "Japan National Police Agency"),
            _f("Can I make phone calls on trains in Japan?",
               "Voice calls are discouraged; keep your phone on silent ('manner mode') and avoid calls.",
               "JR rail etiquette"),
            _f("Do I remove my shoes indoors in Japan?",
               "Yes. Remove shoes when entering homes, ryokan, temples and many traditional venues.",
               "JNTO"),
            _f("Where can I smoke in Japan?",
               "Street smoking is restricted in many areas; use designated smoking areas only.",
               "Local ordinances"),
        ],
    },
    {
        "name": "UAE / Dubai — conduct & alcohol",
        "source": "UAE Government",
        "city": "Dubai",
        "country": "UAE",
        "facts": [
            _f("Can I drink alcohol in Dubai?",
               "Only in licensed venues and hotels. Public drinking and being drunk in public are offences.",
               "UAE law"),
            _f("What is the dress code in the UAE?",
               "Dress modestly in public — cover shoulders and knees, especially in malls and near mosques.",
               "Dubai Tourism"),
            _f("Is public display of affection allowed in the UAE?",
               "Public affection can be penalised; keep it discreet.",
               "UAE Penal Code"),
            _f("Can I eat in public during Ramadan in the UAE?",
               "Avoid eating, drinking or smoking in public during daylight hours in Ramadan.",
               "UAE law"),
        ],
    },
    {
        "name": "Singapore — fines & public rules",
        "source": "Singapore Statutes",
        "country": "Singapore",
        "facts": [
            _f("Is chewing gum banned in Singapore?",
               "Selling and importing gum is banned. Chewing isn't itself an offence, but improper disposal is fined as littering.",
               "Singapore Regulation of Imports/Exports"),
            _f("Is jaywalking fined in Singapore?",
               "Yes. Crossing within 50m of a designated crossing, or against the light, is fined.",
               "Road Traffic Act"),
            _f("What is the littering fine in Singapore?",
               "Littering carries heavy fines starting around S$300, with corrective work for repeat offenders.",
               "NEA"),
            _f("Can I vape in Singapore?",
               "No. E-cigarettes and vapes are banned — possession and use are offences.",
               "Tobacco (Control) Act"),
        ],
    },
    {
        "name": "USA — driving, tipping & alcohol",
        "source": "US State & Federal law",
        "country": "USA",
        "facts": [
            _f("Can I turn right on a red light in the USA?",
               "Generally yes, after a full stop, unless a sign prohibits it. New York City bans right-on-red by default.",
               "State traffic codes"),
            _f("Do I need to tip in the USA?",
               "Yes. Tipping 15–20% at restaurants is expected, plus tips for taxis, bars and hotels.",
               "US custom"),
            _f("What is the drinking age in the USA?",
               "21 nationwide. Carry photo ID — you will be asked for it.",
               "Federal/State law"),
            _f("Can I drink alcohol in public in the USA?",
               "Open-container laws prohibit public drinking in most states and cities.",
               "State law"),
        ],
    },
    {
        "name": "UK — driving & essentials",
        "source": "UK Highway Code / Gov.uk",
        "city": "London",
        "country": "UK",
        "facts": [
            _f("Which side of the road does the UK drive on?",
               "The LEFT.",
               "UK Highway Code"),
            _f("What is the emergency number in the UK?",
               "999 (or 112).",
               "Gov.uk"),
            _f("What is the London congestion charge?",
               "A daily charge applies to drive within central London's congestion zone during charging hours.",
               "Transport for London"),
        ],
    },
    {
        "name": "Thailand — laws & alcohol",
        "source": "Thai law",
        "country": "Thailand",
        "facts": [
            _f("What are alcohol sale hours in Thailand?",
               "Alcohol is generally sold 11:00–14:00 and 17:00–24:00, and is banned on certain Buddhist holidays.",
               "Thai Alcohol Control Act"),
            _f("Can I vape in Thailand?",
               "No. E-cigarettes are illegal to import or sell and can lead to fines or arrest.",
               "Thai Customs"),
            _f("Is it illegal to insult the monarchy in Thailand?",
               "Yes. Lèse-majesté is a serious crime — avoid any criticism of the royal family.",
               "Thai Criminal Code Sec. 112"),
        ],
    },
    {
        "name": "Italy — ZTL & hotel registration",
        "source": "Codice della Strada",
        "country": "Italy",
        "facts": [
            _f("What is a ZTL in Italy?",
               "A Limited Traffic Zone (Zona a Traffico Limitato) in city centres. Driving in without a permit triggers automatic camera fines.",
               "Codice della Strada"),
            _f("Do Italian hotels keep my passport?",
               "Hotels must register guests with the police (schedina alloggiati) but should only view your passport, not keep it.",
               "Italian public security law (TULPS)"),
        ],
    },
]
