<?php

namespace App\Console\Commands;

use App\Models\AbilityBankQuestion;
use App\Services\QuestionBankCsvImportService;
use Illuminate\Console\Command;
use Throwable;

class ImportAbilityQuestionBankCommand extends Command
{
    protected $signature = 'majorfit:import-question-bank
        {--path= : Path ke file CSV bank soal (default: database/data/majorfit_bank_soal_600_soal.csv)}
        {--source=MAJORFIT_INTERNAL_600_V1 : Kode sumber bank soal untuk kunci idempoten}
        {--update-existing : Perbarui soal yang sudah ada bila isi berubah (tetap tidak mengaktifkan otomatis)}
        {--strict-600 : Gagalkan impor bila distribusi tidak persis 600 soal (100/kelas)}
        {--dry-run : Validasi dan pratinjau hasil tanpa menulis ke database}';

    protected $description = 'Impor CSV Bank Soal Asah Kemampuanku SD (kelas 1–6) secara tervalidasi dan idempoten.';

    public function handle(QuestionBankCsvImportService $importer): int
    {
        $path = $this->option('path') ?: database_path('data/majorfit_bank_soal_600_soal.csv');
        $source = (string) ($this->option('source') ?: AbilityBankQuestion::DEFAULT_SOURCE_CODE);
        $updateExisting = (bool) $this->option('update-existing');
        $strict600 = (bool) $this->option('strict-600');
        $dryRun = (bool) $this->option('dry-run');

        $this->info("Memproses CSV bank soal: {$path}");
        $this->line("Kode sumber: {$source}" . ($dryRun ? ' [DRY RUN]' : '') . ($updateExisting ? ' [UPDATE EXISTING]' : ' [SKIP EXISTING]'));

        try {
            $result = $importer->importFromPath($path, [
                'source_code' => $source,
                'file_name' => basename($path),
                'update_existing' => $updateExisting,
                'strict_600' => $strict600,
                'dry_run' => $dryRun,
            ]);
        } catch (Throwable $e) {
            $this->error('Impor gagal: ' . $e->getMessage());

            return self::FAILURE;
        }

        $summary = $result['summary'];
        $report = $result['validation_report'];

        if (! $result['success']) {
            $this->error("Validasi CSV gagal dengan {$summary['error_count']} error:");
            foreach ($report['row_errors'] as $err) {
                $this->line("  - Baris {$err['line']} [{$err['field']}]: {$err['message']}");
            }

            return self::FAILURE;
        }

        $this->table(
            ['Metrik', 'Jumlah'],
            [
                ['Total baris valid', $summary['total_rows']],
                ['Baru ditambahkan', $summary['inserted_count']],
                ['Diperbarui', $summary['updated_count']],
                ['Dilewati (sudah ada)', $summary['skipped_count']],
                ['Status awal: draft (siap review)', $summary['draft_count']],
                ['Status awal: needs_revision', $summary['needs_revision_count']],
                ['Catatan lintas kelas (info)', $report['info_flagged_count'] ?? 0],
                ['Grup duplikat lintas kelas', $report['cross_grade_duplicate_groups'] ?? 0],
                ['Soal kapitalisasi valid', count($report['case_only_option_questions'] ?? [])],
                ['Blueprint 600 terpenuhi', ($report['meets_600_blueprint'] ?? false) ? 'YA' : 'TIDAK'],
            ]
        );

        $hardItems = $report['hard_flagged_items'] ?? [];
        if (count($hardItems) > 0) {
            $this->warn('Soal yang ditandai needs_revision (tidak dihapus, menunggu tinjauan admin/guru):');
            foreach ($hardItems as $item) {
                $reasons = implode(' | ', array_map(fn ($f) => $f['message'], $item['flags']));
                $this->line("  - {$item['code']} [{$item['subject']} - {$item['topic']}]: {$reasons}");
            }
        }

        if (! empty($report['case_only_option_questions'])) {
            $this->info('Soal perbedaan kapitalisasi terverifikasi valid (case-sensitive): ' . implode(', ', $report['case_only_option_questions']));
        }

        return self::SUCCESS;
    }
}
