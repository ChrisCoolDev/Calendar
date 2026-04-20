<x-mail::message>
# {{ __('emails.greeting') }}

{!! \Illuminate\Support\Str::markdown(__('emails.body', [
    'name' => $person->name,
    'date' => \Carbon\Carbon::parse($person->birthDate)->translatedFormat('d F')
])) !!}

{{ __('emails.action') }}

<x-mail::button :url="config('app.url')">
{{ __('emails.button') }}
</x-mail::button>

{{ __('emails.footer') }}<br>
{{ config('app.name') }}
</x-mail::message>
