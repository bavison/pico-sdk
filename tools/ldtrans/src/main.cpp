/*
 * Copyright (c) 2026 Raspberry Pi Ltd.
 *
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include <cerrno>
#include <cstdlib>
#include <cstdio>

#include <filesystem>
#include <iostream>
#include <optional>
#include <string_view>
#include <system_error>

#include "Diagnostic.h"
#include "lexer.h"
#include "main.h"
#include "OutputWriter.h"
#include "parser.hpp"
#include "version.h"

/* Queue of top-level files to process */
std::queue<std::unique_ptr<TopLevelSource>> g_input_queue;

int main(int argc, char* argv[])
{
    std::setlocale(LC_CTYPE, "C");

    try {
        auto usage = [](int status) {
            std::cerr << "usage: ldtrans [ldtrans-options] -- [ld-options]\n";
            std::cerr << "ldtrans-options:\n";
            std::cerr << "  -h            --help                  print this usage information\n";
            std::cerr << "  -f <format>   --format=<format>       set output format\n";
            std::cerr << "                --no-provide=<symbol>   ignore PROVIDE for this symbol (may be repeated)\n";
            std::cerr << "  -o <file>     --output=<file>         set output file (- for stdout)\n";
            std::cerr << "  -r            --ram-only              generate RAM-only script\n";
            std::cerr << "                --replace=<from>=<to>   perform search-and-replace on output\n";
            std::cerr << "  -v            --version               print version info\n";
            std::cerr << "  -z <sections> --zero-init=<sections>  override set of sections to zero-initialise\n";
            std::cerr << "supported ld-options:\n";
            std::cerr << "  --defsym=<assignment>                 predefine symbol\n";
            std::cerr << "  --gc-sections                         ignored\n";
            std::cerr << "  -L<path>                              add to include search path\n";
            std::cerr << "  -Map=<file>                           ignored\n";
            std::cerr << "  --script=<file>                       add to input scripts\n";
            std::cerr << "  --wrap=<symbol>                       ignored\n";
            std::cerr << "   -z <keyword>                         ignored\n";
            exit(status);
        };
        auto option = [](std::string_view str,
                              std::string_view prefix)
                              -> std::optional<std::string_view> {
            if (str.size() < prefix.size() ||
                    str.compare(0, prefix.size(), prefix) != 0)
                return std::nullopt;
            return str.substr(prefix.size());
        };

        std::filesystem::path output_base;
        std::string_view format_name;
        std::string_view zero_init_sections = ".bss* COMMON .gnu.linkonce.tb.* .sbss* .tbss .tbss.* .tcommon";

        int i;
        for (i = 1; i < argc; ++i) {
            std::string_view arg(argv[i]);
            if (arg == "-h" || arg == "--help") {
                usage(EXIT_SUCCESS);
            } else if (i+1 <argc && arg == "-f") {
                format_name = argv[++i];
            } else if (auto a = option(arg, "--format=")) {
                format_name = *a;
            } else if (auto a = option(arg, "--no-provide=")) {
                g_script.no_provide.insert(g_script.identifiers.toId(std::string(*a)));
            } else if (i+1 < argc && arg == "-o") {
                output_base = argv[++i];
            } else if (auto a = option(arg, "--output=")) {
                output_base = *a;
            } else if (arg == "-r" || arg == "--ram-only") {
                g_script.ram_only = true;
            } else if (auto a = option(arg, "--replace=")) {
                auto pos = a->find('=');
                if (pos == std::string_view::npos || pos == 0 || pos == a->length()-1)
                    throw(std::runtime_error("--replace=" + std::string(*a) + ": error: syntax error"));
                g_script.replacement = { std::string(a->substr(0, pos)), std::string(a->substr(pos + 1)) };
            } else if (arg == "-v" || arg == "--version") {
                // Print version information
                std::cout << "ldtrans version: " LDTRANS_VERSION_STRING << std::endl;
                exit(EXIT_SUCCESS);
            } else if (i+1 <argc && arg == "-z") {
                zero_init_sections = argv[++i];
            } else if (auto a = option(arg, "--zero-init=")) {
                zero_init_sections = *a;
            } else if (arg == "--") {
                // Move on to ld options
                break;
            } else {
                // Unrecognised option
                usage(EXIT_FAILURE);
            }
        }
        if (i == argc) {
            // Didn't find -- option
            usage(EXIT_FAILURE);
        }
        for (++i; i < argc; ++i) {
            std::string_view arg(argv[i]);
            if (auto a = option(arg, "--defsym=")) {
                // Handle symbol definition from command line
                // Only direct (=) assignment is permitted here
                // Perform minimal sanity checks: the string should conform to
                // <symbol>=<non-empty-expresion>
                // with no embedded semicolons that would terminate the code we inject!
                enum {
                    start,
                    identifier,
                    assignment,
                    expression
                } state = start;
                for (auto c : *a) {
                    switch (state) {
                    case start:
                        if (isalpha(static_cast<unsigned char>(c)) || c == '_' || c == '.')
                            state = identifier;
                        else
                            goto invalid_defsym;
                        break;
                    case identifier:
                        if (isalnum(static_cast<unsigned char>(c)) || c == '_' || c == '.' || c == '-')
                            state = identifier;
                        else if (c == '=')
                            state = assignment;
                        else
                            goto invalid_defsym;
                        break;
                    case assignment:
                    case expression:
                        if (c != ';')
                            state = expression;
                        else
                            goto invalid_defsym;
                        break;
                    }
                }
                if (state != expression) {
invalid_defsym:
                    throw(std::runtime_error("--defsym=" + std::string(*a) + ": error: syntax error"));
                }
                g_input_queue.push(std::make_unique<DefSymSource>(std::string(*a)));
            } else if (arg == "--gc-sections") {
                // Ignore
            } else if (auto a = option(arg, "-L")) {
                // Handle search path
                g_source_manager.addSearchPath(std::string(*a));
            } else if (auto a = option(arg, "-Map=")) {
                // Ignore
            } else if(auto a = option(arg, "--script=")) {
                // Handle input script file
                g_input_queue.push(std::make_unique<ScriptSource>(std::string(*a)));
            } else if (auto a = option(arg, "--wrap=")) {
                // Ignore
            } else if (i+1 < argc && arg == "-z") {
                // Ignore but skip next word
                ++i;
            } else {
                // Unrecognised option
                usage(EXIT_FAILURE);
            }
        }

        // Split zero init sections at spaces
        for (size_t pos = 0; (pos = zero_init_sections.find_first_not_of(' ', pos)) != std::string_view::npos; ) {
            auto end = zero_init_sections.find(' ', pos);
            if (end == std::string_view::npos)
                end = zero_init_sections.length();
            g_script.zero_init_sections.emplace_back(zero_init_sections.substr(pos, end - pos));
            pos = end;
        }

        // Now process the input scripts and defsyms in order
        if (g_input_queue.empty())
            throw(std::runtime_error("No input provided"));
        auto& input = *g_input_queue.front();
        lexer_set_initial_input(input);
        yy::parser parser;
        parser.parse();
        // Subsequent inputs are pulled from the queue during <<EOF>> handling within parser.parse()

        // Analyse
        g_script.SortDefinitions();
        g_script.EvaluateDefinitions();

        // Now emit the output file
        auto& writer = OutputWriter::lookup_writer(format_name);
        writer.write(g_script, output_base);

        return EXIT_SUCCESS;
    }
    catch (const DiagnosticError& e) {
        std::cerr << e.format();
        return EXIT_FAILURE;
    }
    catch (const std::exception& e) {
        std::cerr << e.what() << "\n";
        return EXIT_FAILURE;
    }
}
