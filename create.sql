-- Чистка (без ENGINE/AUTO_INCREMENT)
DROP TABLE IF EXISTS review          CASCADE;
DROP TABLE IF EXISTS stay_services   CASCADE;
DROP TABLE IF EXISTS room_stay       CASCADE;
DROP TABLE IF EXISTS booking_payment CASCADE;
DROP TABLE IF EXISTS booking         CASCADE;
DROP TABLE IF EXISTS service         CASCADE;
DROP TABLE IF EXISTS room            CASCADE;
DROP TABLE IF EXISTS room_type       CASCADE;
DROP TABLE IF EXISTS employee        CASCADE;
DROP TABLE IF EXISTS guest           CASCADE;

-- 1) guest
CREATE TABLE guest (
  id_guest     INT           NOT NULL PRIMARY KEY,
  fname        VARCHAR(100)  NOT NULL,
  lname        VARCHAR(100)  NOT NULL,
  dateofbirth  DATE,
  nat          VARCHAR(255),
  email        VARCHAR(255),
  phone        VARCHAR(30),
  address      VARCHAR(255),
  CONSTRAINT uq_guest_email UNIQUE (email),
  CONSTRAINT chk_guest_email CHECK (email IS NULL OR email LIKE '%@%')
);

-- 2) employee
CREATE TABLE employee (
  id_emp       INT           NOT NULL PRIMARY KEY,
  fname        VARCHAR(100)  NOT NULL,
  lname        VARCHAR(100)  NOT NULL,
  dateofbirth  DATE,
  email        VARCHAR(255),
  phnumber     VARCHAR(30),
  role         VARCHAR(30)   NOT NULL,
  hired_date   DATE          NOT NULL,
  salary       DECIMAL(12,2),
  work_d       VARCHAR(100),
  CONSTRAINT uq_employee_email UNIQUE (email),
  CONSTRAINT chk_employee_role  CHECK (role IN ('reception','housekeeping','manager','maintenance','kitchen','admin')),
  CONSTRAINT chk_employee_salary CHECK (salary IS NULL OR salary >= 0)
);

-- 3) room_type
CREATE TABLE room_type (
  id_rt        INT            NOT NULL PRIMARY KEY,
  name         VARCHAR(100)   NOT NULL,
  capacity     INT            NOT NULL,
  type1         VARCHAR(30),             -- напр. 'std','dlx','suite'
  numbeds      INT,
  pricepernight DECIMAL(10,2) NOT NULL,
  CONSTRAINT chk_rt_capacity  CHECK (capacity >= 1),
  CONSTRAINT chk_rt_numbeds1  CHECK (numbeds IS NULL OR numbeds >= 1),
  CONSTRAINT chk_rt_numbeds2  CHECK (numbeds IS NULL OR numbeds <= capacity),
  CONSTRAINT chk_rt_price     CHECK (pricepernight >= 0)
);

-- 4) room
CREATE TABLE room (
  id_r         INT           NOT NULL PRIMARY KEY,
  id_rt        INT           NOT NULL,
  room_number  VARCHAR(10)   NOT NULL,
  status_s     VARCHAR(30)   NOT NULL,
  CONSTRAINT uq_room_number UNIQUE (room_number),
  CONSTRAINT fk_room_type FOREIGN KEY (id_rt) REFERENCES room_type(id_rt) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT chk_room_status CHECK (status_s IN ('available','occupied','maintenance','out_of_service'))
);

-- 5) service (каталог услуг)
CREATE TABLE service (
  id_serv      INT            NOT NULL PRIMARY KEY,
  name         VARCHAR(100)   NOT NULL,
  price        DECIMAL(10,2)  NOT NULL,
  description  VARCHAR(255),
  duration     TIME,
  CONSTRAINT uq_service_name UNIQUE (name),
  CONSTRAINT chk_service_price    CHECK (price >= 0),
  CONSTRAINT chk_service_duration CHECK (duration IS NULL OR duration > TIME '00:00:00')
);

-- 6) booking
CREATE TABLE booking (
  id_bk        INT           NOT NULL PRIMARY KEY,
  id_guest     INT,
  check_in     DATE          NOT NULL,
  check_out    DATE          NOT NULL,
  status_s     VARCHAR(30)   NOT NULL,
  notes        VARCHAR(255),
  created_date DATE          NOT NULL,
  created_time TIME          NOT NULL,
  created_by   INT,
  CONSTRAINT fk_booking_guest   FOREIGN KEY (id_guest)  REFERENCES guest(id_guest)   ON UPDATE RESTRICT ON DELETE SET NULL,
  CONSTRAINT fk_booking_creator FOREIGN KEY (created_by) REFERENCES employee(id_emp) ON UPDATE RESTRICT ON DELETE SET NULL,
  CONSTRAINT chk_booking_dates  CHECK (check_out > check_in),
  CONSTRAINT chk_booking_status CHECK (status_s IN ('reserved','checked_in','checked_out','cancelled'))
);

-- 7) booking_payment
CREATE TABLE booking_payment (
  id_paym      INT            NOT NULL PRIMARY KEY,
  id_bk        INT            NOT NULL,
  paid_date    DATE           NOT NULL,
  paid_time    TIME           NOT NULL,
  amount       DECIMAL(10,2)  NOT NULL,
  method       VARCHAR(20)    NOT NULL,
  status_p     VARCHAR(20)    NOT NULL,
  transaction_ref VARCHAR(100),
  CONSTRAINT fk_paym_booking FOREIGN KEY (id_bk) REFERENCES booking(id_bk) ON UPDATE RESTRICT ON DELETE CASCADE,
  CONSTRAINT chk_paym_amount CHECK (amount > 0),
  CONSTRAINT chk_paym_method CHECK (method  IN ('card','cash','transfer','online')),
  CONSTRAINT chk_paym_status CHECK (status_p IN ('pending','paid','refunded'))
);

-- 8) room_stay (факт проживания)
CREATE TABLE room_stay (
  id_stay      INT           NOT NULL PRIMARY KEY,
  id_bk        INT           NOT NULL,
  id_r         INT           NOT NULL,
  checkin_date DATE          NOT NULL,
  checkin_time TIME          NOT NULL,
  checkout_date DATE,
  checkout_time TIME,
  notes        VARCHAR(255),
  status       VARCHAR(20)   NOT NULL,
  CONSTRAINT fk_stay_booking FOREIGN KEY (id_bk) REFERENCES booking(id_bk) ON UPDATE RESTRICT ON DELETE CASCADE,
  CONSTRAINT fk_stay_room    FOREIGN KEY (id_r)  REFERENCES room(id_r)     ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT chk_stay_time CHECK (
    checkout_date IS NULL
    OR checkout_date > checkin_date
    OR (checkout_date = checkin_date AND checkout_time > checkin_time)
  ),
  CONSTRAINT chk_stay_status CHECK (status IN ('in_house','checked_out','no_show','cancelled'))
);

-- 9) stay_services (оказанные услуги во время проживания)
CREATE TABLE stay_services (
  id_servs     INT            NOT NULL PRIMARY KEY,
  id_stay      INT            NOT NULL,
  id_serv      INT            NOT NULL,
  start_date   DATE           NOT NULL,
  start_time   TIME           NOT NULL,
  end_date     DATE,
  end_time     TIME,
  status_s     VARCHAR(20)    NOT NULL,
  id_emp     INT,
  CONSTRAINT fk_bsvc_stay    FOREIGN KEY (id_stay) REFERENCES room_stay(id_stay) ON UPDATE RESTRICT ON DELETE CASCADE,
  CONSTRAINT fk_bsvc_service FOREIGN KEY (id_serv) REFERENCES service(id_serv)   ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_bsvc_staff   FOREIGN KEY (id_emp) REFERENCES employee(id_emp)  ON UPDATE RESTRICT ON DELETE SET NULL,
  CONSTRAINT chk_bsvc_time CHECK (
    end_date IS NULL
    OR end_date > start_date
    OR (end_date = start_date AND end_time >= start_time)
  ),
  CONSTRAINT chk_bsvc_status CHECK (status_s IN ('ordered','in_progress','completed','cancelled')),
  CONSTRAINT uq_bsvc_once UNIQUE (id_stay, id_serv, start_date, start_time)
);

-- 10) review
CREATE TABLE review (
  id_rv        INT           NOT NULL PRIMARY KEY,
  rating       INT           NOT NULL,
  comment      VARCHAR(500),
  created_date DATE          NOT NULL,
  created_time TIME          NOT NULL,
  CONSTRAINT chk_review_rating CHECK (rating BETWEEN 1 AND 5)
);

-- Индексы
CREATE INDEX idx_booking_guest   ON booking(id_guest);
CREATE INDEX idx_room_rt         ON room(id_rt);
CREATE INDEX idx_stay_booking    ON room_stay(id_bk);
CREATE INDEX idx_stay_room       ON room_stay(id_r);
CREATE INDEX idx_bsvc_stay       ON stay_services(id_stay);
CREATE INDEX idx_bsvc_serv       ON stay_services(id_serv);
CREATE INDEX idx_paym_booking    ON booking_payment(id_bk);
