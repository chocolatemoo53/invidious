var video_data = JSON.parse(document.getElementById('video_data').textContent);

var spinnerHTML = '<div role="status" style="text-align:center"><div class="loading"><i aria-hidden="true" class="icon ion-ios-refresh"></i></div><span class="sr-only">' + (video_data.loading_text || 'Loading…') + '</span></div>';
var spinnerHTMLwithHR = spinnerHTML + '<hr>';
var comments_sort = 'top';

String.prototype.supplant = function (o) {
    return this.replace(/{([^{}]*)}/g, function (a, b) {
        var r = o[b];
        return typeof r === 'string' || typeof r === 'number' ? r : a;
    });
};

function toggle_comments(event) {
    var target = event.target.closest('a');
    var body = target.closest('div').parentNode.children[1];
    if (body.style.display === 'none') {
        target.textContent = '[ − ]';
        target.setAttribute('aria-expanded', 'true');
        body.style.display = '';
    } else {
        target.textContent = '[ + ]';
        target.setAttribute('aria-expanded', 'false');
        body.style.display = 'none';
    }
}

function hide_youtube_replies(event) {
    var target = event.target;

    var sub_text = target.getAttribute('data-inner-text');
    var inner_text = target.getAttribute('data-sub-text');

    var body = target.parentNode.parentNode.children[1];
    body.style.display = 'none';

    target.textContent = sub_text;
    target.onclick = show_youtube_replies;
    target.setAttribute('data-inner-text', inner_text);
    target.setAttribute('data-sub-text', sub_text);
    target.setAttribute('aria-expanded', 'false');
}

function show_youtube_replies(event) {
    var target = event.target;

    var sub_text = target.getAttribute('data-inner-text');
    var inner_text = target.getAttribute('data-sub-text');

    var body = target.parentNode.parentNode.children[1];
    body.style.display = '';

    target.textContent = sub_text;
    target.onclick = hide_youtube_replies;
    target.setAttribute('data-inner-text', inner_text);
    target.setAttribute('data-sub-text', sub_text);
    target.setAttribute('aria-expanded', 'true');
}

function get_youtube_comments() {
    var comments = document.getElementById('comments');

    var fallback = comments.innerHTML;
    comments.innerHTML = spinnerHTML;

    var baseUrl = video_data.base_url || '/api/v1/comments/'+ video_data.id
    var url = baseUrl +
        '?format=html' +
        '&hl=' + video_data.preferences.locale +
        '&thin_mode=' + video_data.preferences.thin_mode +
        '&sort_by=' + comments_sort;

    if (video_data.ucid) {
        url += '&ucid=' + video_data.ucid
    }

    var onNon200 = function (xhr) {
        if (!video_data.comments_enabled) {
            comments.innerHTML = `
            <div id="comments-turned-off-on-video-message" class="h-box v-box">
                <p><b>${video_data.comments_youtube_disabled_text}</b></p>
            </div>`;
        } else {
            comments.innerHTML = fallback; 
        }

    };

    if (video_data.params.comments[1] === 'youtube')
        onNon200 = function (xhr) {};

    helpers.xhr('GET', url, {retries: 5, entity_name: 'comments'}, {
        on200: function (response) {
            var commentInnerHtml = ' \
            <div> \
                <h2 class="comments-heading"> \
                    <a href="javascript:void(0)" role="button" aria-expanded="true" aria-controls="comments-body" aria-label="{commentsText}">[ − ]</a> \
                    {commentsText}  \
                </h2> \
                <b> \
                '
                if (video_data.comments_top_text) {
                    commentInnerHtml += comments_sort === 'top'
                        ? ' {topText} | <a href="javascript:void(0)" role="button" data-sort="new">{newestText}</a>'
                        : ' <a href="javascript:void(0)" role="button" data-sort="top">{topText}</a> | {newestText}';
                }
                commentInnerHtml += ' </b> \
            </div> \
            <div id="comments-body">{contentHtml}</div> \
            <hr>'
            commentInnerHtml = commentInnerHtml.supplant({
                contentHtml: response.contentHtml,
                topText: video_data.comments_top_text,
                newestText: video_data.comments_newest_text,
                commentsText: video_data.comments_text.supplant({
                    // toLocaleString correctly splits number with local thousands separator. e.g.:
                    // '1,234,567.89' for user with English locale
                    // '1 234 567,89' for user with Russian locale
                    // '1.234.567,89' for user with Portuguese locale
                    commentCount: response.commentCount.toLocaleString()
                })
            });
            comments.innerHTML = commentInnerHtml;
            comments.children[0].children[0].children[0].onclick = toggle_comments;
            var sort_link = comments.querySelector('[data-sort]');
            if (sort_link) sort_link.onclick = function () {
                comments_sort = sort_link.getAttribute('data-sort');
                get_youtube_comments();
            };
        },
        onNon200: onNon200, // declared above
        onError: function (xhr) {
            comments.innerHTML = spinnerHTML;
        },
        onTimeout: function (xhr) {
            comments.innerHTML = spinnerHTML;
        }
    });
}

function get_youtube_replies(target, load_more, load_replies) {
    var continuation = target.getAttribute('data-continuation');

    var body = target.parentNode.parentNode;
    var fallback = body.innerHTML;
    body.innerHTML = spinnerHTML;
    var baseUrl = video_data.base_url || '/api/v1/comments/'+ video_data.id
    var url = baseUrl +
        '?format=html' +
        '&hl=' + video_data.preferences.locale +
        '&thin_mode=' + video_data.preferences.thin_mode +
        '&continuation=' + continuation;

    if (video_data.ucid) {
        url += '&ucid=' + video_data.ucid
    }
    if (load_replies) url += '&action=action_get_comment_replies';

    helpers.xhr('GET', url, {}, {
        on200: function (response) {
            if (load_more) {
                body = body.parentNode.parentNode;
                body.removeChild(body.lastElementChild);
                var countBefore = body.children.length;
                body.insertAdjacentHTML('beforeend', response.contentHtml);
                var firstNew = body.children[countBefore];
                if (firstNew) {
                    var focusTarget = firstNew.querySelector('a[href], button') || firstNew;
                    if (focusTarget === firstNew) firstNew.setAttribute('tabindex', '-1');
                    focusTarget.focus();
                }
            } else {
                body.removeChild(body.lastElementChild);

                var p = document.createElement('p');
                var a = document.createElement('a');
                p.appendChild(a);

                a.href = 'javascript:void(0)';
                a.setAttribute('role', 'button');
                a.setAttribute('aria-expanded', 'true');
                a.onclick = hide_youtube_replies;
                a.setAttribute('data-sub-text', video_data.hide_replies_text);
                a.setAttribute('data-inner-text', video_data.show_replies_text);
                a.textContent = video_data.hide_replies_text;

                var div = document.createElement('div');
                div.innerHTML = response.contentHtml;

                body.appendChild(p);
                body.appendChild(div);
                a.focus();
            }
        },
        onNon200: function (xhr) {
            body.innerHTML = fallback;
        },
        onTimeout: function (xhr) {
            console.warn('Pulling comments failed');
            body.innerHTML = fallback;
        }
    });
}