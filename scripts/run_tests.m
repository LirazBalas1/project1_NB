function results = run_tests
%RUN_TESTS Entry point to execute all unit tests from any cwd.

    here = fileparts(mfilename('fullpath'));
    root = fileparts(here);
    addpath(root);
    addpath(fullfile(root, 'tests'));

    suite = matlab.unittest.TestSuite.fromFolder(fullfile(root, 'tests'), ...
        'IncludingSubfolders', false);
    runner = matlab.unittest.TestRunner.withTextOutput;
    results = runner.run(suite);
    if any([results.Failed])
        error('run_tests:failed', '%d test(s) failed.', sum([results.Failed]));
    end
end
