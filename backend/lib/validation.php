<?php
// Lecture et validation des données envoyées par l'application.

function request_body(): array
{
    $raw = file_get_contents('php://input');
    if ($raw === '' || $raw === false) {
        return [];
    }
    $data = json_decode($raw, true);
    if (!is_array($data)) {
        fail('Le corps de la requête doit être un objet JSON valide.', 400);
    }
    return $data;
}

/**
 * Valide un tableau de données champ par champ et accumule les erreurs.
 * Les méthodes retournent la valeur nettoyée (ou la valeur par défaut).
 */
class Validator
{
    private $data;
    private $errors = [];

    public function __construct(array $data)
    {
        $this->data = $data;
    }

    public function has(string $field): bool
    {
        return array_key_exists($field, $this->data) && $this->data[$field] !== null;
    }

    public function string(string $field, string $label, int $max = 255, bool $required = true, int $min = 1): ?string
    {
        if (!$this->has($field)) {
            if ($required) {
                $this->errors[$field] = "$label est obligatoire.";
            }
            return null;
        }
        $value = trim((string) $this->data[$field]);
        if ($required && $value === '') {
            $this->errors[$field] = "$label est obligatoire.";
        } elseif ($value !== '' && mb_strlen($value) < $min) {
            $this->errors[$field] = "$label doit contenir au moins $min caractères.";
        } elseif (mb_strlen($value) > $max) {
            $this->errors[$field] = "$label ne doit pas dépasser $max caractères.";
        }
        return $value;
    }

    public function email(string $field, bool $required = true): ?string
    {
        $value = $this->string($field, "L'adresse e-mail", 150, $required);
        if ($value !== null && $value !== '' && !filter_var($value, FILTER_VALIDATE_EMAIL)) {
            $this->errors[$field] = "L'adresse e-mail n'est pas valide.";
        }
        return $value === null ? null : mb_strtolower($value);
    }

    public function password(string $field, string $label = 'Le mot de passe', bool $required = true): ?string
    {
        if (!$this->has($field) || $this->data[$field] === '') {
            if ($required) {
                $this->errors[$field] = "$label est obligatoire.";
            }
            return null;
        }
        $value = (string) $this->data[$field];
        if (strlen($value) < 8 || !preg_match('/[A-Za-z]/', $value) || !preg_match('/\d/', $value)) {
            $this->errors[$field] = "$label doit contenir au moins 8 caractères, dont une lettre et un chiffre.";
        }
        return $value;
    }

    public function date(string $field, string $label, bool $required = true): ?string
    {
        if (!$this->has($field) || $this->data[$field] === '') {
            if ($required) {
                $this->errors[$field] = "$label est obligatoire.";
            }
            return null;
        }
        $value = (string) $this->data[$field];
        $date = DateTime::createFromFormat('!Y-m-d', $value);
        if (!$date || $date->format('Y-m-d') !== $value) {
            $this->errors[$field] = "$label doit être une date au format AAAA-MM-JJ.";
            return null;
        }
        return $value;
    }

    public function int(string $field, string $label, int $min, int $max, bool $required = true): ?int
    {
        if (!$this->has($field) || $this->data[$field] === '') {
            if ($required) {
                $this->errors[$field] = "$label est obligatoire.";
            }
            return null;
        }
        $value = filter_var($this->data[$field], FILTER_VALIDATE_INT);
        if ($value === false || $value < $min || $value > $max) {
            $this->errors[$field] = "$label doit être un nombre entre $min et $max.";
            return null;
        }
        return $value;
    }

    public function choice(string $field, string $label, array $allowed, bool $required = true): ?string
    {
        if (!$this->has($field) || $this->data[$field] === '') {
            if ($required) {
                $this->errors[$field] = "$label est obligatoire.";
            }
            return null;
        }
        $value = (string) $this->data[$field];
        if (!in_array($value, $allowed, true)) {
            $this->errors[$field] = "$label n'est pas une valeur autorisée.";
            return null;
        }
        return $value;
    }

    /** Liste d'identifiants entiers (ex. membres d'un projet). */
    public function idList(string $field, string $label): array
    {
        if (!$this->has($field)) {
            return [];
        }
        if (!is_array($this->data[$field])) {
            $this->errors[$field] = "$label doit être une liste.";
            return [];
        }
        $ids = [];
        foreach ($this->data[$field] as $id) {
            $value = filter_var($id, FILTER_VALIDATE_INT);
            if ($value === false || $value < 1) {
                $this->errors[$field] = "$label contient un identifiant invalide.";
                return [];
            }
            $ids[] = $value;
        }
        return array_values(array_unique($ids));
    }

    public function addError(string $field, string $message): void
    {
        $this->errors[$field] = $message;
    }

    /** Arrête la requête (422) si au moins une erreur a été détectée. */
    public function check(): void
    {
        if ($this->errors) {
            fail('Certaines informations sont invalides.', 422, $this->errors);
        }
    }
}

/** Paramètre entier de l'URL (?project_id=3), null s'il est absent ou invalide. */
function query_int(string $name): ?int
{
    if (!isset($_GET[$name]) || $_GET[$name] === '') {
        return null;
    }
    $value = filter_var($_GET[$name], FILTER_VALIDATE_INT);
    return $value === false ? null : $value;
}

function query_string(string $name): ?string
{
    if (!isset($_GET[$name])) {
        return null;
    }
    $value = trim((string) $_GET[$name]);
    return $value === '' ? null : $value;
}
