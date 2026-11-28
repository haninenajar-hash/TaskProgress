<?php
// Réponses JSON et erreurs de l'API.

class ApiException extends Exception
{
    public $status;
    public $errors;

    public function __construct(string $message, int $status = 400, array $errors = [])
    {
        parent::__construct($message);
        $this->status = $status;
        $this->errors = $errors;
    }
}

function json_response($data, int $status = 200): void
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode($data, JSON_UNESCAPED_UNICODE);
    exit;
}

/** Interrompt la requête avec un message d'erreur lisible par l'application. */
function fail(string $message, int $status = 400, array $errors = []): void
{
    throw new ApiException($message, $status, $errors);
}
