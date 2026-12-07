import { Body, Controller, Get, Inject, Module, Param, ParseUUIDPipe, Put, Query } from "@nestjs/common";
import { ApiProperty, ApiPropertyOptional, ApiSecurity, ApiTags } from "@nestjs/swagger";
import { IsOptional, IsString, Length, Matches } from "class-validator";
import { CurrentActor } from "../auth/current-actor.decorator";
import { HANGWISE_DATA, type HangwiseData } from "../data/hangwise-data";
import { DomainError } from "../domain/errors";
import { presentAvailability, presentCompanion } from "../domain/present";
import type { Actor } from "../domain/types";
import { CompanionHoursService } from "./companion-hours.service";

class ListCompanionsQuery {
  @ApiPropertyOptional({ example: "Bangkok" })
  @IsOptional()
  @IsString()
  @Length(2, 80)
  city?: string;
}

class SetHoursDto {
  @ApiProperty({ example: "11:00", description: "Daily opening time in Asia/Bangkok, on the hour or half hour." })
  @IsString()
  @Matches(/^([01]\d|2[0-3]):(00|30)$/)
  opensAt!: string;

  @ApiProperty({ example: "23:00", description: "Daily closing time in Asia/Bangkok. 24:00 means midnight." })
  @IsString()
  @Matches(/^(([01]\d|2[0-3]):(00|30)|24:00)$/)
  closesAt!: string;
}

@ApiTags("companions")
@ApiSecurity("devUser")
@ApiSecurity("devSecret")
@Controller("v1/companions")
export class CompanionsController {
  constructor(
    @Inject(HANGWISE_DATA) private readonly data: HangwiseData,
    private readonly hours: CompanionHoursService,
  ) {}

  @Get()
  async list(@Query() query: ListCompanionsQuery) {
    const rows = await this.data.listListedCompanions(query.city);
    return rows.map(presentCompanion);
  }

  @Get("me/hours")
  myHours(@CurrentActor() actor: Actor) {
    return this.hours.get(actor);
  }

  @Put("me/hours")
  setMyHours(@CurrentActor() actor: Actor, @Body() body: SetHoursDto) {
    return this.hours.set(actor, body);
  }

  @Get(":id")
  async get(@Param("id", ParseUUIDPipe) id: string) {
    return presentCompanion(await this.listed(id));
  }

  @Get(":id/availability")
  async availability(@Param("id", ParseUUIDPipe) id: string) {
    const companion = await this.listed(id);
    const windows = await this.data.listAvailability(companion.id);
    return windows.map(presentAvailability);
  }

  private async listed(id: string) {
    const companion = await this.data.getCompanion(id);
    if (!companion || companion.status !== "listed") {
      throw new DomainError("NOT_FOUND", "Companion not found.", 404);
    }
    return companion;
  }
}

@Module({ controllers: [CompanionsController], providers: [CompanionHoursService] })
export class CompanionsModule {}
