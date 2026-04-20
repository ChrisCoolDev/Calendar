<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use App\Models\Person;
use App\Mail\BirthdayReminder;
use Illuminate\Support\Facades\Mail;
use Carbon\Carbon;

class SendBirthdayReminders extends Command
{
    /**
     * The name and signature of the console command.
     *
     * @var string
     */
    protected $signature = 'app:send-birthday-reminders';

    /**
     * The console command description.
     *
     * @var string
     */
    protected $description = 'Send email reminders to users for upcoming birthdays in 2 days';

    /**
     * Execute the console command.
     */
    public function handle()
    {
        // Target date is exactly 2 days from today
        $targetDate = Carbon::now()->addDays(2);
        $targetMonth = $targetDate->month;
        $targetDay = $targetDate->day;

        $this->info("Looking for birthdays on {$targetDay}-{$targetMonth}...");

        // Fetch people whose birthdate month and day matches the target
        $people = Person::with('user')->get()->filter(function ($person) use ($targetMonth, $targetDay) {
            // Need to parse birthdate (stored as d-m-Y due to accessor) to check month and day
            try {
                $birthDate = Carbon::createFromFormat('d-m-Y', $person->birthDate);
                return $birthDate->month === $targetMonth && $birthDate->day === $targetDay;
            } catch (\Exception $e) {
                return false;
            }
        });

        $this->info("Found " . $people->count() . " upcoming birthdays.");

        foreach ($people as $person) {
            if ($person->user && $person->user->email) {
                // Send localized email
                Mail::to($person->user)->send(new BirthdayReminder($person));
                $this->info("Reminder sent to {$person->user->email} for {$person->name}");
            }
        }

        $this->info('Birthday reminders have been processed successfully.');
    }
}
