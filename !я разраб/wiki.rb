require 'webrick'
require 'json'
require 'erb'

DATA_FILE = File.join(__dir__, 'data', 'wiki.json')
TEMPLATE_DIR = __dir__

def load_anime
  JSON.parse(
    File.read(DATA_FILE, encoding: 'utf-8'),
    symbolize_names: false
  )
rescue => e
  puts "Ошибка загрузки данных: #{e.message}"
  []
end

def save_anime(title, description, release_date)
  data = load_anime

  new_id = data.empty? ? 1 : data.map { |a| a['id'] }.max + 1

  data << {
    'id' => new_id,
    'title' => title,
    'description' => description,
    'release_date' => release_date
  }

  File.write(
    DATA_FILE,
    JSON.pretty_generate(data),
    encoding: 'utf-8'
  )
end

server = WEBrick::HTTPServer.new(
  Port: 8080
)

# Главная страница
server.mount_proc '/' do |req, res|
  anime_list = load_anime

  template = ERB.new(
    File.read(
      File.join(TEMPLATE_DIR, 'index.erb'),
      encoding: 'utf-8'
    )
  )

  res.body = template.result(binding)
  res['Content-Type'] = 'text/html; charset=utf-8'
end

# Страница аниме
server.mount_proc '/anime' do |req, res|
  id = req.query['id']&.to_i

  anime = load_anime.find do |a|
    a['id'] == id
  end

  if anime
    template = ERB.new(
      File.read(
        File.join(TEMPLATE_DIR, 'anime.erb'),
        encoding: 'utf-8'
      )
    )

    res.body = template.result(binding)
  else
    res.status = 404
    res.body = 'Аниме не найдено'
  end

  res['Content-Type'] = 'text/html; charset=utf-8'
end

# Добавление аниме
server.mount_proc '/add' do |req, res|
  if req.request_method == 'POST'

    title = req.query['title']
    description = req.query['description']
    release_date = req.query['release_date']

    save_anime(title, description, release_date)

    res.status = 302
    res['Location'] = '/'
  else
    template = ERB.new(
      File.read(
        File.join(TEMPLATE_DIR, 'add.erb'),
        encoding: 'utf-8'
      )
    )

    res.body = template.result
  end

  res['Content-Type'] = 'text/html; charset=utf-8'
end

# Остановка сервера
trap('INT') do
  server.shutdown
end

puts 'Сервер запущен: http://localhost:8080'
server.mount '/wiki.css', WEBrick::HTTPServlet::FileHandler,
             File.join(__dir__, 'wiki.css')
server.mount '/tyanka.png', WEBrick::HTTPServlet::FileHandler,
             File.join(__dir__, 'tyanka.png')
server.start