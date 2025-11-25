#!/usr/bin/env python3
"""
Enhanced warning checker for FarmChain Clarity contract
"""

import re

def check_warnings(file_path):
    """Check for potential warnings and improvements in Clarity code"""
    warnings = []
    suggestions = []
    
    with open(file_path, 'r') as f:
        content = f.read()
        lines = content.split('\n')
    
    # Check for unused variables or functions
    function_names = re.findall(r'define-(?:public|read-only)\s+\(([a-zA-Z0-9-]+)', content)
    
    # Check for potential security issues
    if 'tx-sender' in content and 'asserts!' not in content:
        warnings.append("Using tx-sender without proper authorization checks")
    
    # Check for missing input validation
    public_functions = re.findall(r'define-public\s+\([^)]+\)', content)
    for func in public_functions:
        if 'asserts!' not in func:
            warnings.append(f"Public function may lack input validation")
    
    # Check for hardcoded values
    hardcoded_numbers = re.findall(r'\bu\d{3,}\b', content)
    if hardcoded_numbers:
        suggestions.append("Consider using constants for large numbers")
    
    # Check for missing error handling
    if content.count('unwrap!') > content.count('unwrap-panic'):
        suggestions.append("Good use of unwrap! for error handling")
    
    # Check for map operations without existence checks
    map_gets = content.count('map-get?')
    map_sets = content.count('map-set')
    if map_sets > map_gets:
        warnings.append("More map-set operations than map-get? checks")
    
    # Check for missing documentation
    functions_with_docs = content.count(';;')
    total_functions = len(function_names)
    if functions_with_docs < total_functions * 2:
        suggestions.append("Consider adding more documentation comments")
    
    return warnings, suggestions

def main():
    file_path = '/home/gamp/FarmChain/contracts/farmchain.clar'
    
    print("🔍 Checking for warnings in FarmChain contract...")
    print("=" * 50)
    
    warnings, suggestions = check_warnings(file_path)
    
    if warnings:
        print("⚠️  WARNINGS FOUND:")
        for i, warning in enumerate(warnings, 1):
            print(f"  {i}. {warning}")
        print()
    
    if suggestions:
        print("💡 SUGGESTIONS:")
        for i, suggestion in enumerate(suggestions, 1):
            print(f"  {i}. {suggestion}")
        print()
    
    if not warnings and not suggestions:
        print("✅ No warnings found!")
    
    return len(warnings) > 0

if __name__ == "__main__":
    main()
