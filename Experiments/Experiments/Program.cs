using System.Diagnostics;

static void RunSQLScriptFile(string path)
{
    var process = new Process();

    process.StartInfo.FileName = "D:\\Program Files\\PostgreSQL\\17\\bin\\psql.exe";
    process.StartInfo.Arguments = $"-h localhost -p 5432 -U postgres -d assignment3 -f \"{path}\"";

    process.StartInfo.UseShellExecute = false;
    process.StartInfo.RedirectStandardOutput = true;
    process.StartInfo.RedirectStandardError = true;

    process.Start();

    string output = process.StandardOutput.ReadToEnd();
    string errors = process.StandardError.ReadToEnd();

    process.WaitForExit();

    if (process.ExitCode != 0)
    {
        Console.WriteLine($"Script {path} failed.");
        Console.WriteLine(output);
        Console.WriteLine(errors);
        Console.WriteLine();
    }
    else
    {
        Console.WriteLine($"Script {path} completed successfully.");
    }
}

RunSQLScriptFile("..\\..\\..\\..\\..\\setup.sql");

foreach (int size in new List<int>([1000, 10_000, 100_000]))
{
    foreach (string type in new List<string>(["heap", "temp"]))
    {
        foreach (string commitMode in new List<string>(["single", "batch", "each"]))
        {
            string outputFile = Path.Combine(Path.GetTempPath(), $"experiment_{type}_{size}_{commitMode}.sql");

            string content = File.ReadAllText($"..\\..\\..\\..\\..\\experiment_{commitMode}.sql");
            content = content.Replace("$type", type).Replace("$size", size.ToString());

            int repetitions = commitMode == "single" ? 1 : 50;

            for (int i = 1; i <= repetitions; i++)
            {
                string currContent = content.Replace("$numRun", i.ToString());

                try
                {
                    File.WriteAllText(outputFile, currContent);

                    RunSQLScriptFile(outputFile);
                }
                finally
                {
                    File.Delete(outputFile);
                }
            }
        }
    }
}

Console.WriteLine("Press any key to close...");
Console.ReadKey();