#!/usr/bin/env python3
"""
Basic Clarity syntax checker for FarmChain contract
"""

import re

def check_clarity_syntax(file_path):
    """Basic syntax validation for Clarity code"""
    errors = []
    warnings = []
    
    with open(file_path, 'r') as f:
        content = f.read()
        lines = content.split('\n')
    
    # Check for balanced parentheses
    paren_count = 0
    for i, line in enumerate(lines, 1):
        for char in line:
            if char == '(':
                paren_count += 1
            elif char == ')':
                paren_count -= 1
                if paren_count < 0:
                    errors.append(f"Line {i}: Unmatched closing parenthesis")
                    paren_count = 0
    
    if paren_count > 0:
        errors.append(f"End of file: {paren_count} unmatched opening parentheses")
    
    # Check for common Clarity patterns
    required_patterns = [
        (r'define-map', 'define-map declarations'),
        (r'define-public', 'public function definitions'),
        (r'define-read-only', 'read-only function definitions'),
        (r'define-constant', 'constant definitions'),
        (r'define-data-var', 'data variable definitions')
    ]
    
    for pattern, description in required_patterns:
        if not re.search(pattern, content):
            warnings.append(f"No {description} found")
    
    # Check for proper error handling
    if 'err u' not in content:
        warnings.append("No error constants defined")
    
    # Check for input validation
    if 'asserts!' not in content:
        warnings.append("No input validation (asserts!) found")
    
    return errors, warnings

def main():
    file_path = '/home/gamp/FarmChain/contracts/farmchain.clar'
    
    print("🔍 Checking FarmChain Clarity contract syntax...")
    print("=" * 50)
    
    try:
        errors, warnings = check_clarity_syntax(file_path)
        
        if not errors and not warnings:
            print("✅ Contract syntax looks good!")
            print("📊 Basic validation passed")
        else:
            if errors:
                print("❌ ERRORS FOUND:")
                for error in errors:
                    print(f"  • {error}")
                print()
            
            if warnings:
                print("⚠️  WARNINGS:")
                for warning in warnings:
                    print(f"  • {warning}")
                print()
        
        # Count lines
        with open(file_path, 'r') as f:
            line_count = len(f.readlines())
        
        print(f"📏 Contract has {line_count} lines")
        
        if line_count >= 250:
            print("✅ Line count requirement met (250+ lines)")
        else:
            print(f"❌ Line count requirement not met ({line_count} < 250)")
            
    except FileNotFoundError:
        print(f"❌ Contract file not found: {file_path}")
    except Exception as e:
        print(f"❌ Error checking syntax: {e}")

if __name__ == "__main__":
    main()
