// Simple vanilla JavaScript to replace jQuery for toggle functionality
// No external dependencies needed

function toggleDiv(divId) {
    const element = document.getElementById(divId);
    if (element) {
        if (element.style.display === 'none') {
            element.style.display = 'block';
        } else {
            element.style.display = 'none';
        }
    }
}

function toggleAll() {
    const divs = document.getElementsByTagName('div');
    for (let i = 0; i < divs.length; i++) {
        const div = divs[i];
        if (div.id) {  // Only toggle divs with IDs
            toggleDiv(div.id);
        }
    }
}

// Initialize - collapse all divs by default if they have a data-collapsed attribute
document.addEventListener('DOMContentLoaded', function() {
    const collapsible = document.querySelectorAll('[data-collapsed="true"]');
    collapsible.forEach(function(element) {
        element.style.display = 'none';
    });
});
